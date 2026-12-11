import Foundation
import NitroModules

// Protocol for download event callbacks
protocol DownloaderDelegate: AnyObject {
  func downloadDidBegin(jobId: Int, contentLength: Int64, headers: [AnyHashable: Any]?)
  func downloadDidProgress(jobId: Int, contentLength: Int64, bytesWritten: Int64)
  func downloadDidComplete(jobId: Int, statusCode: Int, bytesWritten: Int64)
  func downloadDidError(jobId: Int, error: Error)
  func downloadCanBeResumed(jobId: Int)
  func downloadCleanup(jobId: Int)
}

/// `@unchecked Sendable`: the public API runs on Fs2's `downloaderQueue`, the delegate callbacks on
/// URLSession's delegate queue, and `stopDownload`'s cancel handler on yet another thread. Every
/// field is therefore behind `lock`, one field access at a time, like `Fs2Stream`'s state classes.
/// The lock is never held while calling `delegate`: Fs2 calls in here from inside
/// `downloaderQueue.sync`, and its delegate methods take that queue, so holding it would deadlock.
/// Read-modify-write sequences (progress throttling, status code) run only on the serial delegate
/// queue, so per-field locking is enough.
final class Downloader: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
  private let lock = NSLock()

  private func sync<T>(_ body: () -> T) -> T {
    lock.lock()
    defer { lock.unlock() }
    return body()
  }

  private weak var _delegate: DownloaderDelegate?
  var delegate: DownloaderDelegate? {
    get { sync { _delegate } }
    set { sync { _delegate = newValue } }
  }

  // Single download state
  private var _jobId: Int = 1
  private var _url: URL?
  private var _destination: String?
  private var _task: URLSessionDownloadTask?
  private var _resumeData: Data?
  private var _session: URLSession?
  private var _expectedContentLength: Int64 = -1
  private var _headers: [String: String]?
  private var _options: DownloadFileOptions?
  private var _statusCode: Int? = nil
  private var _lastProgressEmitTimestamp: TimeInterval = 0
  private var _lastProgressValue: Int = -1

  private var jobId: Int {
    get { sync { _jobId } }
    set { sync { _jobId = newValue } }
  }
  private var url: URL? {
    get { sync { _url } }
    set { sync { _url = newValue } }
  }
  private var destination: String? {
    get { sync { _destination } }
    set { sync { _destination = newValue } }
  }
  private var task: URLSessionDownloadTask? {
    get { sync { _task } }
    set { sync { _task = newValue } }
  }
  private var resumeData: Data? {
    get { sync { _resumeData } }
    set { sync { _resumeData = newValue } }
  }
  private var session: URLSession? {
    get { sync { _session } }
    set { sync { _session = newValue } }
  }
  private var expectedContentLength: Int64 {
    get { sync { _expectedContentLength } }
    set { sync { _expectedContentLength = newValue } }
  }
  private var headers: [String: String]? {
    get { sync { _headers } }
    set { sync { _headers = newValue } }
  }
  private var options: DownloadFileOptions? {
    get { sync { _options } }
    set { sync { _options = newValue } }
  }
  private var statusCode: Int? {
    get { sync { _statusCode } }
    set { sync { _statusCode = newValue } }
  }
  private var lastProgressEmitTimestamp: TimeInterval {
    get { sync { _lastProgressEmitTimestamp } }
    set { sync { _lastProgressEmitTimestamp = newValue } }
  }
  private var lastProgressValue: Int {
    get { sync { _lastProgressValue } }
    set { sync { _lastProgressValue = newValue } }
  }

  // MARK: - Public API

  func startDownload(from url: URL, to destination: String, headers: [String: String]?, options: DownloadFileOptions?) {
    if let options = options {
      jobId = Int(options.jobId)
    }

    if FileManager.default.fileExists(atPath: destination) {
      do {
        let fileHandle = try FileHandle(forWritingTo: URL(fileURLWithPath: destination))
        try fileHandle.close()
      } catch {
        // If file cannot be opened for writing, call error delegate and do not start download
        delegate?.downloadDidError(jobId: jobId, error: NSError(domain: "Downloader", code: NSURLErrorFileDoesNotExist, userInfo: [NSLocalizedDescriptionKey: "Failed to write target file at path: \(destination)"]))
        return
      }
    }

    self.url = url
    self.destination = destination
    self.headers = headers
    self.options = options
    expectedContentLength = -1
    resumeData = nil

    var config: URLSessionConfiguration
    var isBackground = false
    if let options = options {
      isBackground = options.background ?? false
    }

    if isBackground {
      let uuid = UUID().uuidString
      config = URLSessionConfiguration.background(withIdentifier: "com.margelo.nitro.fs2.downloader.\(uuid)")
      if let discretionary = options?.discretionary {
        config.isDiscretionary = discretionary
      }
    } else {
      config = URLSessionConfiguration.default
    }

    if let cacheable = options?.cacheable, !cacheable {
      config.urlCache = nil
    }

    if let headers = headers {
      config.httpAdditionalHeaders = headers
    }

    if let readTimeout = options?.readTimeout {
      config.timeoutIntervalForRequest = Double(readTimeout) / 1000.0
    }

    if let backgroundTimeout = options?.backgroundTimeout {
      config.timeoutIntervalForResource = Double(backgroundTimeout) / 1000.0
    }

    let session = URLSession(configuration: config, delegate: self, delegateQueue: nil)
    let task = session.downloadTask(with: url)
    self.session = session
    self.task = task
    task.resume()
  }

  func stopDownload() {
    guard let task = task else { return }
    task.cancel { resumeDataOrNil in
      self.resumeData = resumeDataOrNil
    }
  }

  func resumeDownload() {
    guard let resumeData = resumeData else { return }
    var config: URLSessionConfiguration
    var isBackground = false
    if let options = options {
      isBackground = options.background ?? false
    }
    if isBackground {
      let uuid = UUID().uuidString
      config = URLSessionConfiguration.background(withIdentifier: "com.margelo.nitro.fs2.downloader.\(uuid)")
      if let discretionary = options?.discretionary {
        config.isDiscretionary = discretionary
      }
    } else {
      config = URLSessionConfiguration.default
    }
    if let headers = headers {
      config.httpAdditionalHeaders = headers
    }
    let session = URLSession(configuration: config, delegate: self, delegateQueue: nil)
    let task = session.downloadTask(withResumeData: resumeData)
    self.session = session
    self.task = task
    self.resumeData = nil
    task.resume()
  }

  func isResumable() -> Bool {
    return resumeData != nil
  }

  private func clearState() {
    url = nil
    destination = nil
    task = nil
    session = nil
    expectedContentLength = -1
    headers = nil
    options = nil
    resumeData = nil
    statusCode = nil
    lastProgressEmitTimestamp = 0
    lastProgressValue = -1
  }

  // MARK: - URLSessionDownloadDelegate

  func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
    if statusCode == nil, let httpResponse = downloadTask.response as? HTTPURLResponse {
      statusCode = httpResponse.statusCode
    }

    if expectedContentLength == -1 && totalBytesExpectedToWrite > 0 {
      expectedContentLength = totalBytesExpectedToWrite
      // Get headers from response
      if let httpResponse = downloadTask.response as? HTTPURLResponse {
        let headers = httpResponse.allHeaderFields as? [String: String]
        delegate?.downloadDidBegin(jobId: jobId, contentLength: totalBytesExpectedToWrite, headers: headers)
      } else {
        delegate?.downloadDidBegin(jobId: jobId, contentLength: totalBytesExpectedToWrite, headers: nil)
      }
    }

    // Only fire progress if statusCode is 200 (legacy behavior)
    guard statusCode == 200 else { return }

    // Progress throttling logic
    let now = Date().timeIntervalSince1970
    let progressInterval = options?.progressInterval ?? 0
    let progressDivider = options?.progressDivider ?? 0
    var shouldEmit = false

    if progressInterval > 0 {
      if now - lastProgressEmitTimestamp > Double(progressInterval) / 1000.0 {
        lastProgressEmitTimestamp = now
        shouldEmit = true
      }
    } else if !progressDivider.isFinite || Int(progressDivider.rounded(.down)) <= 0 {
      // Anything that does not round down to a usable step - 0, a negative, NaN, or a
      // fraction like 0.5 - means "no throttling". Truncating a fraction to Int gave 0 and
      // trapped on the `% 0` below.
      shouldEmit = true
    } else {
      let divider = Int(progressDivider.rounded(.down))
      // Divider logic: emit only if percent changed by divider
      let percent = totalBytesExpectedToWrite > 0 ? Int((Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)) * 100) : 0
      if percent % divider == 0 {
        if percent != lastProgressValue || totalBytesWritten == totalBytesExpectedToWrite {
          lastProgressValue = percent
          shouldEmit = true
        }
      }
    }
    if shouldEmit {
      delegate?.downloadDidProgress(jobId: jobId, contentLength: totalBytesExpectedToWrite, bytesWritten: totalBytesWritten)
    }
  }

  func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
    guard let destination = destination else { return }
    defer {
      self.session?.finishTasksAndInvalidate()
      self.clearState()
      delegate?.downloadCleanup(jobId: jobId)
    }

    if statusCode == nil, let httpResponse = downloadTask.response as? HTTPURLResponse {
      statusCode = httpResponse.statusCode
    }
    let code = statusCode ?? 200

    // Move file to destination
    let fileManager = FileManager.default
    let destURL = URL(fileURLWithPath: destination)

    guard (200...299).contains(code) else {
      delegate?.downloadDidComplete(jobId: jobId, statusCode: code, bytesWritten: 0)
      return
    }

    do {
      // Remove existing file if present
      if fileManager.fileExists(atPath: destURL.path) {
        try fileManager.removeItem(at: destURL)
      }
      try fileManager.moveItem(at: location, to: destURL)
      // Get file size
      let attrs = try fileManager.attributesOfItem(atPath: destURL.path)
      let size = (attrs[.size] as? NSNumber)?.int64Value ?? 0
      delegate?.downloadDidComplete(jobId: jobId, statusCode: code, bytesWritten: size)
    } catch {
      delegate?.downloadDidError(jobId: jobId, error: error)
    }
  }

  func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
    var keepResumeState = false
    defer {
      self.session?.finishTasksAndInvalidate()
      if !keepResumeState {
        self.clearState()
      }
      delegate?.downloadCleanup(jobId: jobId)
    }

    if let error = error as NSError? {
      print("[Downloader] didCompleteWithError: \(error), userInfo: \(error.userInfo)")
      if let resumeData = error.userInfo[NSURLSessionDownloadTaskResumeData] as? Data {
        self.resumeData = resumeData
        keepResumeState = true
        delegate?.downloadCanBeResumed(jobId: jobId)
      } else {
        delegate?.downloadDidError(jobId: jobId, error: error)
      }
    } else {
      // No error, already handled in didFinishDownloadingTo
    }
  }
}

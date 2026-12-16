package com.margelo.nitro.fs2

import com.facebook.proguard.annotations.DoNotStrip
import com.rnfs2.Fs2StreamImpl

@DoNotStrip
class Fs2Stream : Fs2StreamImpl() {
    companion object : HybridFs2StreamSpec.Companion {
        override fun constructor(): Fs2Stream = Fs2Stream()
    }
}

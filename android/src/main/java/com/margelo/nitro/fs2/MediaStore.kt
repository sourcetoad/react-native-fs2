package com.margelo.nitro.fs2

import com.facebook.proguard.annotations.DoNotStrip
import com.rnfs2.MediaStoreImpl

@DoNotStrip
class MediaStore : MediaStoreImpl() {
    companion object : HybridMediaStoreSpec.Companion {
        override fun constructor(): MediaStore = MediaStore()
    }
}

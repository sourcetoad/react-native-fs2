package com.margelo.nitro.fs2

import com.facebook.proguard.annotations.DoNotStrip
import com.rnfs2.Fs2Impl

@DoNotStrip
class Fs2 : Fs2Impl() {
    companion object : HybridFs2Spec.Companion {
        override fun constructor(): Fs2 = Fs2()
    }
}

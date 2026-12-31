package com.vicajilau.lasfuesas

import com.ryanheise.audioservice.AudioServiceActivity

class MainActivity : AudioServiceActivity() {
    override fun onStop() {
        super.onStop()
        if (!isChangingConfigurations) LauncherIcon.matchTheme(this)
    }
}

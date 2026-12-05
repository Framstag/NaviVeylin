package com.naviveylin.ui

import androidx.compose.runtime.Composable
import com.naviveylin.platform.about.AboutDialog as PlatformAboutDialog

/**
 * Shell entry point for the about dialog: a screen that assembles several features belongs to `shell`, so the
 * platform screens import this wrapper instead of naming `platform/about` beside their own feature.
 */
@Composable
fun AboutDialog(onDismiss: () -> Unit) {
    PlatformAboutDialog(onDismiss = onDismiss)
}
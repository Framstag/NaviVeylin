package com.naviveylin.ui

import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import com.naviveylin.core.details.ContactLink
import com.naviveylin.platform.attribution.OsmAttributionOverlay as PlatformOsmAttributionOverlay
import com.naviveylin.platform.attribution.launchContactLink as platformLaunchContactLink
import com.naviveylin.platform.attribution.openUrl as platformOpenUrl

@Composable
fun OsmAttributionOverlay(interactionTick: Int, modifier: Modifier = Modifier) {
    PlatformOsmAttributionOverlay(interactionTick = interactionTick, modifier = modifier)
}

fun openUrl(context: Context, url: String) {
    platformOpenUrl(context, url)
}

fun launchContactLink(context: Context, link: ContactLink): Boolean =
    platformLaunchContactLink(context, link)

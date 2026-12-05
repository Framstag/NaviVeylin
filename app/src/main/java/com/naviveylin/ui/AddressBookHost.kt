package com.naviveylin.ui

import androidx.compose.runtime.Composable
import com.framstag.libosmscout.client.LocationEntry
import com.naviveylin.platform.addressbook.AddressBookRationaleDialog as PlatformAddressBookRationaleDialog
import com.naviveylin.platform.addressbook.AddressBookSearchContent as PlatformAddressBookSearchContent
import com.naviveylin.platform.addressbook.AddressBookViewModel as PlatformAddressBookViewModel

/** The phone search sheet's view model, re-exported so a platform screen names one shell symbol. */
typealias AddressBookViewModel = PlatformAddressBookViewModel

@Composable
fun AddressBookSearchContent(onResultSelected: (LocationEntry) -> Unit) {
    PlatformAddressBookSearchContent(onResultSelected = onResultSelected)
}

@Composable
fun AddressBookRationaleDialog(
    onDismiss: () -> Unit,
    onContinue: () -> Unit,
    onNotNow: () -> Unit
) {
    PlatformAddressBookRationaleDialog(
        onDismiss = onDismiss,
        onContinue = onContinue,
        onNotNow = onNotNow
    )
}

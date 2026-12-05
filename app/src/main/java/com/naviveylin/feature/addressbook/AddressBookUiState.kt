package com.naviveylin.feature.addressbook

import com.framstag.libosmscout.client.LocationEntry
import com.naviveylin.core.addressbook.ContactAddressBookEntry

/**
 * Screen state for the address-book person search sheet.
 *
 * @param selectedContact set when a person with multiple addresses is picked
 *   (address selection step pending); null otherwise.
 * @param resolutionError true when the last resolution found no location.
 *   Transient: cleared by the next query edit, reload, or resolution attempt,
 *   and rendered as a non-blocking banner over the contact list.
 * @param resolvedEntry emitted once when a resolution succeeds; the sheet
 *   hands it to the map screen (details view) and calls [consumeResolved].
 */
data class AddressBookUiState(
    val query: String = "",
    val allContacts: List<ContactAddressBookEntry> = emptyList(),
    val filteredContacts: List<ContactAddressBookEntry> = emptyList(),
    val isLoading: Boolean = true,
    val loadFailed: Boolean = false,
    val selectedContact: ContactAddressBookEntry? = null,
    val isResolving: Boolean = false,
    val resolutionError: Boolean = false,
    val resolvedEntry: LocationEntry? = null
)

/**
 * Filter the contact list by name (case-insensitive contains). The query is
 * trimmed first, so a whitespace-only query restores the whole list.
 */
fun filterContacts(
    contacts: List<ContactAddressBookEntry>,
    query: String
): List<ContactAddressBookEntry> {
    val q = query.trim()
    return if (q.isEmpty()) {
        contacts
    } else {
        contacts.filter { it.name.contains(q, ignoreCase = true) }
    }
}

# Online-only client; stock rules stay server-side

The app does not save anything while offline: every buy, sell and expense goes straight to the API, and the app shows a "no connection" state with Retry instead of queueing. We chose this even though the app is used for data entry at fuel stations, where the signal can be weak, because the API is the only place that checks stock. It refuses a sell that would empty a tank below zero or a buy that would overfill it, and it refuses to delete a buy whose fuel has already been sold. A queue on the phone would have to copy those rules and then resolve conflicts with entries made on other phones or in the Laravel admin panel.

## Considered Options

- **Offline queue that syncs later**: entries could be made with no signal, but queued entries could break stock rules once they reach the server, and the person who made them would no longer be on the form to fix them.
- **Offline read cache only**: cheaper, but stock shown offline would be stale and could mislead someone entering a sell. Not worth it for v1.

## Consequences

- Every screen loads fresh from the API; nothing is stored locally except the session tokens and the language setting.
- Adding offline support later means designing conflict handling against server-side stock, not just adding a local database.

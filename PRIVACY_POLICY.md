# Privacy policy

Last updated: 2026-11-30

OffMoney is a personal finance app for Android, with an optional viewer for a computer. This policy describes what it does with your data.

## Data the app stores

OffMoney stores only what you type: your monthly income, your expenses (name, amount, installments and date), your cards (name and color), the month references and a log of the changes you make. Everything is kept in a database inside the app's private storage on your phone. The app also remembers your theme choice (light, dark or system) in the same private storage.

## Data the app collects or shares

None. OffMoney has no account, no analytics, no ads and no crash reporting, and release builds do not request the internet permission. Nothing you type leaves your phone unless you choose to.

## When data leaves your phone

Only through actions you start:

- **Share** sends a text summary of a month to the app you pick in the Android share sheet.
- **Export backup** writes a JSON file with all your data to the location you pick. The file is not encrypted; anyone with access to it can read your finances.

## Viewing on a computer

The project also includes a browser build for viewing your data on a computer. It is served by a small program that runs only on that computer and answers only at `http://127.0.0.1` on a fixed port; nothing is hosted online. The page loads everything it needs (code, fonts and the database engine) from that program and tells the browser to block requests to any other site.

- **Your data gets there only when you import a backup** you exported from the phone. The browser keeps that copy in its own storage for that address, without encryption, until you clear the site's data or import another backup. Anyone with access to that computer account and browser can read it, and so could another program served at the same address and port, which is why the port is fixed and uncommon.
- **Share** copies the month summary to the clipboard instead of sending it to another app. Clipboard history or clipboard sync, if you turned them on in your system, keep that text too.
- **Export backup** downloads the JSON file through the browser.

## Backups and device transfer

Android automatic backup and device-to-device transfer are disabled for OffMoney. Uninstalling the app or clearing its data erases everything, so keep an exported backup somewhere safe.

## Contact

Questions about this policy: [azevedogabicodes@gmail.com](mailto:azevedogabicodes@gmail.com), or [@azevedo1z](https://github.com/azevedo1z) on GitHub.

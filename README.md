# NamesToUsers

An advanced multi-domain Active Directory resolution workspace utility written in PowerShell using Windows Forms interface elements. 

The application ingests unstructured, multi-line bulk input sequences containing user display names, email addresses, usernames, or security group objects, sequentially sweeps an entire Active Directory Forest, resolves ambiguity mappings interactively, and serializes localized `SamAccountName` lists.

## Features
* **Regex Sanitation Filtering:** Processes raw input arrays to automatically isolate clean identifiers out of copy-pasted strings, stripping trailing white-spaces, special formatting artifacts, and embedded wrapper symbols natively.
* **Fallback Forest Auditing Matrix:** Sequentially evaluates individual identifiers across all trusted domains within the active network schema structure (`Get-ADForest`), sweeping by email addresses, full display names, and `SamAccountName` references.
* **Identity Collision Grid Controller:** Leverages integrated structural selection grids (`Out-GridView`) dynamically to halt processing and present full comparative metadata (Domain source, Email mapping, Cloud Sync flags, ID numbers) if multiple matching target records trigger a search collision.
* **Hybrid Cloud Mapping Ingestion:** Programmatically audits individual object attributes (`extensionAttribute10`) during display name verification sweeps to display local infrastructure state classifications (`✅ AADSync` / `❌ Local`) in interactive prompts.
* **Bulk Data Serialization:** Compiles resulting tracking profiles directly into clean, newline-delimited lists, outputting data to a localized tracking file (`SamAccountNames_Resolved.txt`) on your host desktop.

## Prerequisites
* **Windows OS** with PowerShell 5.1+
* **RSAT Active Directory Tools** installed (`ActiveDirectory` module).
* **System.Windows.Forms** and **System.Drawing** .NET generic Assemblies.

## Usage
1. Open an elevated console terminal window and execute the script.
2. In the custom text interface that loads automatically, paste or type your bulk unstructured group, name, or email lists.
3. If an identification collision is hit across the forest domains, select your intended target using the interactive matching metadata panel grid layout.
4. Review your resulting translated account profiles displayed inside the post-execution layout grid, or query the localized output document generated on your Desktop workspace.

<img src="Adobe%20CC%20EA%20Icon.png" alt="Adobe CC EA" width="128">

# Adobe License and Self Service Status EA
![platform][platform-Jamf-shield] ![language][language-zshell-shield]

**macOS** Extension Attribute for use in **Jamf** that reports Adobe Shared Device License status and Adobe Self Service panel/install status.

---

## Overview

| Extension Attribute | SDL Detection | Toolkit Verification | Self Service Status | AppsAutoUpdate Status | Beta Apps Status |
|----------------------|:--------------:|:---------------------:|:---------------------:|:-----------------------:|:-------------------:|
| [Adobe EA.zsh](Adobe%20EA.zsh) | ✅ | ✅ | ✅ | ✅ | ✅ |

---

## Table of Contents

- [What It Does](#what-it-does)
- [Where It Looks](#where-it-looks)
- [How It Works](#how-it-works)
- [Usage](#usage)
- [Notes for Developers](#notes-for-developers)

---

## What It Does

- Detects whether a Mac has been provisioned for Adobe Shared Device Licensing (SDL)
- Verifies an active SDL license through Adobe's licensing toolkit when it's present
- Reports AppsPanel visibility and SelfServeInstalls status from Adobe's Self Service config
- Reports AppsAutoUpdate and beta-apps category status from the same config
- Returns every result as a single pipe-delimited string for Jamf inventory

---

## Where It Looks

**Self Service config:**
```
/Library/Application Support/Adobe/OOBE/Configs/ServiceConfig.xml
```

**System-level paths:**
- `/Library/Application Support/Adobe/OperatingConfigs`
- `/Library/Application Support/Adobe/SLCache`
- `/Library/Application Support/JAMF/ORG/ORG SDL License/adobe-licensing-toolkit`

---

## How It Works

1. **Check for SDL provisioning folders**
   - Looks for `OperatingConfigs` or `SLCache` under `/Library/Application Support/Adobe`; either one existing means the Mac has been provisioned for SDL at some point

2. **Verify the license with Adobe's licensing toolkit**
   - If `adobe-licensing-toolkit` is present and executable, runs `--licenseInformation` and only reports `Licensed (SDL)` once it finds an `AppId`, an active `NpdId`, and a `NAMED_USER_EDUCATION_LAB` deployment mode in the output

3. **Read the Self Service configuration**
   - Parses `ServiceConfig.xml` for the `AppsPanel`, `SelfServeInstalls`, `AppsAutoUpdate`, and `AppsCategories` flags; strips whitespace first so both compact and pretty-printed XML match the same way

4. **Build and return the result**
   - Joins only the values that were actually determined into a single pipe-delimited `<result>` string, so a missing config file doesn't leave empty separators behind

---

## Usage

Intended to be deployed as a Jamf Extension Attribute:

- Runs as root (Jamf Extension Attributes always run as root)
- Scoped to Macs with Adobe Creative Cloud deployed
- No parameters required; no user needs to be logged in

---

## Notes for Developers

- `AppsCategories`' own `enabled` flag gates beta-apps visibility, not just the category's presence in the XML
- An absent XML tag is treated as Adobe's own default value of `true`, not as `Status Unknown`
- `Verification Failed (SDL)` and `Unverified (SDL)` are distinct: the former means the toolkit ran but couldn't confirm an active license, the latter means the toolkit isn't present on this Mac to check at all

[platform-Jamf-shield]: https://img.shields.io/badge/platform-Jamf-blue
[language-zshell-shield]: https://img.shields.io/badge/language-zshell-green
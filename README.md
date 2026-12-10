# MyPulse

Cross-platform financial and activity tracking application built with **Flutter**, **Supabase PostgreSQL**, and **Cloudflare Workers**, developed under **OSVAH Technology** ([osvahtechnology.com](https://osvahtechnology.com)).

## Overview

MyPulse helps track financial activity, bills, and tenant records across platforms while supporting automated transaction capture on Android and a web experience on Cloudflare Workers.

### Key Capabilities
- **Navigation & Sections:** Dashboard, Activity & Bills, Tenants, and Export & Data.
- **Automated Transaction Capture (Android):** Background notification parsing via Android `NotificationListenerService`.
- **Backend & Persistence:** Data storage and sync powered by Supabase PostgreSQL.
- **Multi-Platform Targets:** Flutter codebase supporting Android, Web, iOS, macOS, Windows, and Linux.

## Tech Stack
- **Frontend:** Flutter (Dart)
- **Backend / Database:** Supabase (PostgreSQL)
- **Web Hosting & Edge:** Cloudflare Workers / Pages (`wrangler`)
- **CI/CD:** GitHub Actions

## Project Structure

```text
├── .github/workflows/   # CI/CD pipelines (Android APK build, etc.)
├── android/             # Android native configuration & notification listener setup
├── assets/              # Static assets and media
├── ios/                 # iOS project configuration
├── lib/                 # Core Flutter application source (screens, widgets, services)
├── test/                # Unit and widget tests
└── web/                 # Web assets and entry files

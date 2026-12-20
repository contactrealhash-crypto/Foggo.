## FOGGO Flutter Web Setup Guide

This document covers local development, release builds, API configuration, and current deployment status for the FOGGO Flutter Web cloud drive client.

## Prerequisites

- Flutter SDK (stable channel)
- Chrome or another Chromium-based browser for local web debugging

## Local Run

1. Fetch dependencies:
   flutter pub get

2. Launch the web application locally:
   flutter run -d chrome

## Local Production Build

Generate the release web bundle:
flutter build web --release

The compiled static assets are written to build/web.

## Verification Commands

- Static analysis: flutter analyze
- Unit and widget tests: flutter test

## Backend API Configuration

The FOGGO Flutter Web client targets the Cloudflare Workers API endpoint:

https://foggo-api.foggo-ai.workers.dev

Pass or configure this base URL via your environment/dart-define configuration when running or building locally, for example:
flutter run -d chrome --dart-define=FOGGO_API_BASE_URL=https://foggo-api.foggo-ai.workers.dev

## Current Status and Limitations

- OIDC provider: Not configured. Authentication flows requiring an OIDC identity provider are not active yet.
- Cloudflare R2: Not configured. Object storage for cloud drive file uploads and downloads is not provisioned or connected yet.
- Website deployment: Not deployed. The Flutter Web frontend is currently only runnable and buildable locally; no public hosting deployment is live yet.
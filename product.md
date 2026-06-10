# CompoundingMind Mobile App — Complete Technical Specification

> **Version:** 1.0.0  
> **Last Updated:** April 2026  
> **Purpose:** End-to-end reference document to reproduce the entire application from scratch.

---

## 1. Overview

**CompoundingMind** is a lightweight mobile app that captures and stores URLs/links shared from other apps (YouTube, X/Twitter, Instagram, Reddit, LinkedIn, etc.). Users authenticate via Clerk (same instance as the CompoundingMind website), and saved URLs are stored in a Turso (libSQL) database shared with the website backend.

### Core User Flow
1. User opens app → Sign in via Google / Facebook / LinkedIn (Clerk OAuth)
2. Home screen shows saved URL history as cards with metadata
3. User taps "+" FAB → Pastes a URL → Backend extracts metadata → Saves to Turso DB
4. User taps a card → Opens the URL in browser
5. (Future) User shares from YouTube/X/Instagram → App receives via Android Share Intent

---

## 2. Architecture

```
┌─────────────────┐     HTTPS/JWT      ┌──────────────────┐     libSQL      ┌─────────────────┐
│  Expo Mobile App │ ──────────────────▶│  FastAPI Backend  │ ──────────────▶│   Turso Database  │
│  (React Native)  │                    │  (Python 3.11)    │                │   (knowledgebase) │
│                  │◀──────────────────│                    │◀──────────────│                   │
└─────────────────┘     JSON Response   └──────────────────┘                └─────────────────┘
        │                                        │
        │ OAuth Flow                             │ JWKS Verification
        ▼                                        ▼
┌─────────────────┐                    ┌──────────────────┐
│  Clerk Auth      │                    │  Clerk JWKS       │
│  (game-finch-21) │                    │  Endpoint          │
└─────────────────┘                    └──────────────────┘
```

---

## 3. Tech Stack

| Layer | Technology | Version |
|-------|-----------|---------|
| **Frontend** | Expo (React Native) | SDK 54 |
| **Navigation** | expo-router (file-based) | ~6.0.22 |
| **Auth (Frontend)** | @clerk/clerk-expo | ^2.19.31 |
| **Auth (Backend)** | PyJWT + Clerk JWKS | RS256 |
| **Backend** | FastAPI + Uvicorn | Latest |
| **Database** | Turso (libSQL) | libsql_experimental 0.0.55 |
| **Metadata Extraction** | httpx + BeautifulSoup4 | Latest |
| **Token Storage** | expo-secure-store | ~15.0.8 |
| **OAuth Browser** | expo-web-browser | ~15.0.11 |
| **HTTP Client (FE)** | axios | ^1.15.0 |

---

## 4. Authentication

### Provider: Clerk
- **Instance:** `game-finch-21.clerk.accounts.dev`
- **Shared with:** CompoundingMind website (same user pool)
- **Strategy:** Social OAuth only (no email/password)

### OAuth Providers Enabled
| Provider | Clerk Strategy | Icon Color |
|----------|---------------|------------|
| Google | `oauth_google` | #DB4437 |
| Facebook | `oauth_facebook` | #1877F2 |
| LinkedIn | `oauth_linkedin_oidc` | #0A66C2 |

### Keys & Credentials
| Key | Value | Location |
|-----|-------|----------|
| Clerk Publishable Key | `pk_test_Z2FtZS1maW5jaC0yMS5jbGVyay5hY2NvdW50cy5kZXYk` | Frontend `.env`, Backend `.env` |
| Clerk Secret Key | `sk_test_8Z8RKVQ8LopeDLR6YwEjjIUwJiafLGRUIiFF6CV58q` | Backend `.env` only |
| Clerk Frontend API (decoded) | `https://game-finch-21.clerk.accounts.dev` | Auto-derived from publishable key |
| JWKS URL | `https://game-finch-21.clerk.accounts.dev/.well-known/jwks.json` | Used by backend for JWT verification |

### Auth Flow (Mobile)
1. User taps "Continue with Google/Facebook/LinkedIn"
2. `useOAuth({ strategy })` → `startOAuthFlow()` opens system browser
3. User authenticates on provider → Clerk creates/finds user → redirects to `/oauth-native-callback`
4. `oauth-native-callback.tsx` detects `isSignedIn` → navigates to `/home`
5. Frontend calls `getToken()` → sends JWT in `Authorization: Bearer <token>` header
6. Backend verifies JWT via Clerk JWKS endpoint → extracts `user_id` from `sub` claim

### JWT Token Structure (from Clerk)
```json
{
  "sub": "user_3CDcZMJY5L6CkN2ZSowzmrDMgnr",  // Clerk user ID
  "email": "user@example.com",
  "exp": 1776122629,
  "iat": 1776122569,
  "iss": "https://game-finch-21.clerk.accounts.dev"
}
```

---

## 5. Database

### Provider: Turso (libSQL)
| Config | Value |
|--------|-------|
| Database Name | `knowledgebase` |
| URL | `libsql://knowledgebase-raviy0807.aws-eu-west-1.turso.io` |
| Auth Token | `eyJhbGciOiJFZERTQSIsInR5cCI6IkpXVCJ9.eyJhIjoicnciLCJpYXQiOjE3NzYxNzcxOTQsImlkIjoiMDE5ZDhjNjYtMmIwMS03NGNmLTgwM2ItZmY1ZWNiYWQ4YTgxIiwicmlkIjoiMWU4MjY4OTktM2VhNC00MjY1LWFmZmYtNTAzYTkwZTIxY2MzIn0.dcJTptUAczKD-W5pjKcS3pOPSbtLRnhIMAl0KO8Tnqpc3RH9vApkrj2loCfIhMutGl723_qKwzB3vCmAwchkCg` |
| Region | AWS EU West 1 |

### Table Schema: `saved_urls`
```sql
CREATE TABLE IF NOT EXISTS saved_urls (
    id TEXT PRIMARY KEY,           -- UUID v4
    user_id TEXT NOT NULL,         -- Clerk user ID (e.g., user_3CDcZMJY5L6CkN2ZSowzmrDMgnr)
    url TEXT NOT NULL,             -- The saved URL
    title TEXT,                    -- Extracted page title (OG/Twitter/HTML)
    description TEXT,              -- Extracted description (max 500 chars)
    thumbnail TEXT,                -- OG image / Twitter image URL
    source_platform TEXT,          -- Detected platform (YouTube, Reddit, etc.)
    favicon TEXT,                  -- Site favicon URL
    created_at TEXT NOT NULL       -- ISO 8601 timestamp (UTC)
);

CREATE INDEX IF NOT EXISTS idx_saved_urls_user_id ON saved_urls(user_id);
```

### Query from Website Backend
```sql
SELECT * FROM saved_urls WHERE user_id = 'user_3CDcZMJY5L6CkN2ZSowzmrDMgnr' ORDER BY created_at DESC;
```

---

## 6. Backend API

### Base URL
- Preview: `https://link-vault-26.preview.emergentagent.com/api`
- Local: `http://localhost:8001/api`

### Endpoints

#### `GET /api/health`
- **Auth:** None
- **Response:** `{"status": "healthy", "clerk_configured": true, "database": "turso"}`

#### `GET /api/`
- **Auth:** None
- **Response:** `{"message": "CompoundingMind API is running"}`

#### `POST /api/urls`
- **Auth:** Bearer JWT (Clerk)
- **Body:** `{"url": "https://youtube.com/watch?v=..."}`
- **Action:** Extracts metadata (title, description, thumbnail, platform), saves to Turso
- **Response:**
```json
{
  "id": "uuid",
  "url": "https://...",
  "metadata": {
    "title": "Video Title",
    "description": "...",
    "thumbnail": "https://i.ytimg.com/...",
    "source_platform": "YouTube",
    "favicon": "https://..."
  },
  "created_at": "2026-04-13T23:26:08.465000+00:00"
}
```

#### `GET /api/urls?limit=50&skip=0`
- **Auth:** Bearer JWT (Clerk)
- **Response:** Array of URLResponse objects, sorted by `created_at DESC`

#### `GET /api/urls/count`
- **Auth:** Bearer JWT (Clerk)
- **Response:** `{"count": 5}`

#### `DELETE /api/urls/{url_id}`
- **Auth:** Bearer JWT (Clerk)
- **Response:** `{"success": true, "message": "URL deleted"}`

### Platform Detection
The backend auto-detects these platforms from URLs:
| Platform | URL Patterns |
|----------|-------------|
| YouTube | youtube.com, youtu.be |
| Instagram | instagram.com |
| X (Twitter) | twitter.com, x.com |
| Reddit | reddit.com |
| LinkedIn | linkedin.com |
| Facebook | facebook.com, fb.com |
| TikTok | tiktok.com |
| Medium | medium.com |
| Substack | substack.com |
| GitHub | github.com, gist.github.com |
| Spotify | spotify.com |
| Pinterest | pinterest.com |
| Web | (everything else) |

### Metadata Extraction
Extracts from HTML in this priority order:
- **Title:** `og:title` → `twitter:title` → `<title>` tag
- **Description:** `og:description` → `twitter:description` → `<meta name="description">`
- **Thumbnail:** `og:image` → `twitter:image`
- **Favicon:** `<link rel="icon">` (resolved to absolute URL)

---

## 7. Frontend Screens & Navigation

### File-based Routing (expo-router)
```
app/
├── _layout.tsx          # Root layout: ClerkProvider, auth guard, Stack navigator
├── index.tsx            # Entry: redirects to /home or /sign-in
├── sign-in.tsx          # Social OAuth login (Google, Facebook, LinkedIn)
├── sign-up.tsx          # Redirects to /sign-in (OAuth handles sign-up)
├── home.tsx             # Main screen: URL cards, FAB, pull-to-refresh
├── add-url.tsx          # Modal: paste URL to save
└── oauth-native-callback.tsx  # Handles Clerk OAuth redirect
```

### Screen Details

#### `_layout.tsx` — Root Layout
- Wraps entire app in `<ClerkProvider>` with `tokenCache` (expo-secure-store)
- Calls `WebBrowser.maybeCompleteAuthSession()` for OAuth redirect handling
- `InitialLayout` component: auth guard that redirects based on sign-in state
- Shows branded loading spinner while Clerk initializes

#### `sign-in.tsx` — Sign In Screen
- Three social OAuth buttons: Google, Facebook, LinkedIn
- Uses `useOAuth({ strategy })` hook from `@clerk/clerk-expo`
- Loading state per button while OAuth flow is in progress
- Redirects to `/home` on successful sign-in

#### `home.tsx` — Home Screen (Main)
- Header: CompoundingMind logo + welcome text + sign out button
- Section header: "Your Saved Links" + count badge
- Empty state: icon + instructions when no URLs saved
- URL cards with: thumbnail/placeholder, platform badge (icon + color), title, description, time ago, URL
- Pull-to-refresh via `RefreshControl`
- Auto-refresh on screen focus via `useFocusEffect`
- FAB (floating action button) to navigate to `/add-url`
- Tapping a card opens the URL via `Linking.openURL()`

#### `add-url.tsx` — Add URL Modal
- URL text input with validation
- Auto-prepends `https://` if missing
- Save button sends `POST /api/urls` with Clerk JWT
- Success alert → navigates back to home

#### `oauth-native-callback.tsx` — OAuth Redirect Handler
- Catches Clerk OAuth redirect to `/oauth-native-callback`
- Checks auth state → redirects to `/home` or `/sign-in`

---

## 8. UI Design System

### Color Palette
| Name | Hex | Usage |
|------|-----|-------|
| Background | `#F5F3EE` | All screens, splash screen |
| Primary Green | `#2D5A4A` | Buttons, accents, headings |
| Surface | `#FFFFFF` | Cards, input fields |
| Border | `#E0DED9` | Input borders |
| Muted BG | `#E8E6E1` | Icon backgrounds, separators |
| Text Primary | `#1A1A1A` | Headings, body text |
| Text Secondary | `#666666` | Descriptions, secondary |
| Text Muted | `#999999` | Timestamps, URLs |
| Success BG | `#E8F5E9` | Tips, hints |

### Typography
| Element | Font | Size | Weight |
|---------|------|------|--------|
| Hero heading | Georgia (serif) | 40px | 700 |
| Section title | Georgia (serif) | 20px | 700 |
| Card title | System | 16px | 600 |
| Body text | System | 16px | 400 |
| Badge text | System | 12px | 600 |
| Subtitle/Label | System | 12px | 600 (letter-spacing: 2) |

### Spacing
- Screen padding: 24px
- Card padding: 16px
- Gap between cards: 16px
- Button padding: 16px vertical

### Platform-Specific Colors (URL Cards)
| Platform | Color | Icon |
|----------|-------|------|
| YouTube | `#FF0000` | `logo-youtube` |
| Instagram | `#E4405F` | `logo-instagram` |
| X (Twitter) | `#1DA1F2` | `logo-twitter` |
| Reddit | `#FF4500` | `logo-reddit` |
| LinkedIn | `#0A66C2` | `logo-linkedin` |
| Facebook | `#1877F2` | `logo-facebook` |
| TikTok | `#000000` | `logo-tiktok` |
| GitHub | `#181717` | `logo-github` |
| Web (default) | `#2D5A4A` | `globe-outline` |

---

## 9. Environment Variables

### Frontend (`/frontend/.env`)
```env
EXPO_PUBLIC_CLERK_PUBLISHABLE_KEY=pk_test_Z2FtZS1maW5jaC0yMS5jbGVyay5hY2NvdW50cy5kZXYk
EXPO_PUBLIC_BACKEND_URL=https://link-vault-26.preview.emergentagent.com
```

### Backend (`/backend/.env`)
```env
CLERK_PUBLISHABLE_KEY="pk_test_Z2FtZS1maW5jaC0yMS5jbGVyay5hY2NvdW50cy5kZXYk"
CLERK_SECRET_KEY="sk_test_8Z8RKVQ8LopeDLR6YwEjjIUwJiafLGRUIiFF6CV58q"
TURSO_DATABASE_URL="libsql://knowledgebase-raviy0807.aws-eu-west-1.turso.io"
TURSO_AUTH_TOKEN="eyJhbGciOiJFZERTQSIsInR5cCI6IkpXVCJ9..."
```

### EAS Build (`/frontend/eas.json` — env section)
```json
{
  "EXPO_PUBLIC_CLERK_PUBLISHABLE_KEY": "pk_test_Z2FtZS1maW5jaC0yMS5jbGVyay5hY2NvdW50cy5kZXYk",
  "EXPO_PUBLIC_BACKEND_URL": "https://link-vault-26.preview.emergentagent.com"
}
```

---

## 10. App Configuration (`app.json`)

```json
{
  "name": "CompoundingMind",
  "slug": "compoundingmind",
  "version": "1.0.0",
  "scheme": "compoundingmind",
  "newArchEnabled": false,
  "ios.bundleIdentifier": "com.compoundingmind.app",
  "android.package": "com.compoundingmind.app",
  "ios.config.usesNonExemptEncryption": false,
  "android.edgeToEdgeEnabled": false
}
```

### Android Share Intent Filters
```json
{
  "action": "android.intent.action.SEND",
  "category": ["android.intent.category.DEFAULT"],
  "data": [{ "mimeType": "text/plain" }]
}
```

### Plugins
- `expo-router` — File-based navigation
- `expo-secure-store` — Encrypted token storage
- `expo-splash-screen` — Splash screen (cream background #F5F3EE)
- `expo-web-browser` — OAuth browser flow

---

## 11. Backend Dependencies (`requirements.txt`)

Key packages:
```
fastapi
uvicorn
python-dotenv
PyJWT[crypto]
httpx
beautifulsoup4
libsql-experimental
```

---

## 12. Frontend Dependencies (`package.json`)

Key packages:
```json
{
  "@clerk/clerk-expo": "^2.19.31",
  "expo": "~54.0.34",
  "expo-router": "~6.0.22",
  "expo-secure-store": "~15.0.8",
  "expo-auth-session": "~7.0.11",
  "expo-web-browser": "~15.0.11",
  "axios": "^1.15.0",
  "@expo/vector-icons": "^15.0.3",
  "react": "19.1.0",
  "react-native": "0.81.5"
}
```

---

## 13. EAS Build & Submission

### Build Profiles (`eas.json`)
| Profile | Use Case | Distribution |
|---------|----------|-------------|
| `development` | Dev client for testing | Internal |
| `preview` | APK for Android testing | Internal |
| `production` | App Store / Play Store | Store |

### Build Commands
```bash
# Install EAS CLI
npm install -g eas-cli
eas login

# Initialize project (gets EAS project ID)
cd frontend && yarn install && eas init

# Build
eas build --platform ios --profile production      # App Store
eas build --platform android --profile production  # Play Store
eas build --platform android --profile preview     # Test APK

# Submit
eas submit --platform ios
eas submit --platform android
```

### Placeholders to Replace
| Placeholder | Where | How to Get |
|-------------|-------|-----------|
| `YOUR_EAS_PROJECT_ID` | app.json | Run `eas init` |
| `YOUR_EXPO_USERNAME` | app.json | Your expo.dev username |
| `YOUR_APPLE_ID` | eas.json | Your Apple Developer email |
| `YOUR_APP_STORE_CONNECT_APP_ID` | eas.json | App Store Connect |
| `YOUR_APPLE_TEAM_ID` | eas.json | Apple Developer portal |
| `google-services.json` | eas.json | Google Play Console |

### App Icons Required
| File | Size | Purpose |
|------|------|---------|
| `assets/images/icon.png` | 1024x1024 | iOS App Store icon |
| `assets/images/adaptive-icon.png` | 1024x1024 | Android adaptive icon |
| `assets/images/splash-icon.png` | 200x200+ | Splash screen center icon |
| `assets/images/favicon.png` | 48x48 | Web favicon |

---

## 14. Known Issues & Production Notes

### iOS Crash Fix
- `newArchEnabled` must be `false` — Hermes + New Architecture causes `SIGABRT` crash on iOS production builds with Expo SDK 54
- `edgeToEdgeEnabled` must be `false` — stability issues on older Android devices

### Clerk OAuth on Web Preview
- OAuth redirects to `/oauth-native-callback` route which must exist in expo-router
- `WebBrowser.maybeCompleteAuthSession()` must be called at root layout level

### Share Intent
- Android intent filters configured in `app.json` but only work in EAS builds (not Expo Go)
- iOS share extension requires additional native configuration via EAS build

### Turso Database
- Python SDK (`libsql_experimental`) is synchronous — wrapped in `asyncio.run_in_executor` for FastAPI
- `conn.sync()` called after writes to push to remote Turso server
- Local `local.db` file acts as embedded replica for reads

---

## 15. API Testing Examples

### Health Check
```bash
curl https://link-vault-26.preview.emergentagent.com/api/health
```

### Save URL (requires JWT)
```bash
curl -X POST https://link-vault-26.preview.emergentagent.com/api/urls \
  -H "Authorization: Bearer <clerk_jwt_token>" \
  -H "Content-Type: application/json" \
  -d '{"url": "https://www.youtube.com/watch?v=dQw4w9WgXcQ"}'
```

### Get Saved URLs (requires JWT)
```bash
curl https://link-vault-26.preview.emergentagent.com/api/urls \
  -H "Authorization: Bearer <clerk_jwt_token>"
```

### Get URL Count (requires JWT)
```bash
curl https://link-vault-26.preview.emergentagent.com/api/urls/count \
  -H "Authorization: Bearer <clerk_jwt_token>"
```

### Delete URL (requires JWT)
```bash
curl -X DELETE https://link-vault-26.preview.emergentagent.com/api/urls/<url_id> \
  -H "Authorization: Bearer <clerk_jwt_token>"
```

---

## 16. Accessing URLs from Website Backend

Since the website and mobile app share the same Clerk instance and Turso database:

### Option A: Direct SQL Query
```sql
SELECT * FROM saved_urls 
WHERE user_id = 'user_3CDcZMJY5L6CkN2ZSowzmrDMgnr' 
ORDER BY created_at DESC;
```

### Option B: Call API with Clerk JWT
```javascript
// From your website server (Node.js)
const token = await clerkClient.sessions.getToken(sessionId, 'default');
const response = await fetch('https://link-vault-26.preview.emergentagent.com/api/urls', {
  headers: { 'Authorization': `Bearer ${token}` }
});
const urls = await response.json();
```

---

*This document contains all information needed to fully reproduce the CompoundingMind mobile application.*


# OAuth Setup Guide for Eventyr Mobile & Web

This guide explains how to configure Google and Apple OAuth for both the mobile app and website.

## Prerequisites

1. **Supabase Project** - OAuth providers need to be configured in your Supabase dashboard
2. **Google OAuth Credentials** - For Google sign-in
3. **Apple Developer Account** - For Apple Sign-In (iOS only)

## Supabase Configuration

### 1. Enable OAuth Providers in Supabase

1. Go to your Supabase Dashboard → Authentication → Providers
2. Enable **Google** provider:
   - Add your Google OAuth Client ID
   - Add your Google OAuth Client Secret
   - Add redirect URLs (see below)
3. Enable **Apple** provider:
   - Add your Apple Service ID
   - Add your Apple Secret Key
   - Add redirect URLs (see below)

### 2. Configure Redirect URLs

Add these redirect URLs in your Supabase project settings:

**For Website:**
- `https://yourdomain.com/auth/callback`
- `http://localhost:3000/auth/callback` (for local development)

**For Mobile App (iOS):**
- `com.eventyr.eventyrMobile://login-callback`

**For Mobile App (Android):**
- `com.eventyr.eventyrMobile://login-callback`

## Google OAuth Setup

### 1. Create Google OAuth Credentials

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create a new project or select an existing one
3. Enable "Google+ API"
4. Go to "Credentials" → "Create Credentials" → "OAuth client ID"
5. Create credentials for:
   - **Web application** (for website)
   - **iOS** (Bundle ID: `com.eventyr.eventyrMobile`)
   - **Android** (Package name: `com.eventyr.eventyrMobile`)

### 2. Add Authorized Redirect URIs

For web application credentials, add:
- `https://yourdomain.com/auth/callback`
- `http://localhost:3000/auth/callback`

## Apple Sign-In Setup (iOS)

### 1. Configure in Apple Developer Portal

1. Go to [Apple Developer Portal](https://developer.apple.com/)
2. Navigate to "Certificates, Identifiers & Profiles"
3. Create a new Service ID (or use existing)
4. Enable "Sign in with Apple"
5. Configure domains and redirect URLs
6. Create a Key for Sign in with Apple and download it

### 2. Configure in Xcode

1. Open your iOS project in Xcode
2. Select your target → Signing & Capabilities
3. Add "Sign in with Apple" capability
4. Ensure Bundle Identifier matches your Apple Developer account

## Testing

### Website
1. Navigate to `/login` or `/signup`
2. Click "Google" or "Apple" button
3. Complete OAuth flow
4. Should redirect to `/auth/callback` then to appropriate dashboard

### Mobile App
1. Open the app
2. On login/signup screen, tap "Google" or "Apple" button
3. OAuth flow opens in external browser
4. After authentication, app should receive callback via deep link
5. User should be automatically logged in

## Troubleshooting

### Common Issues

1. **Redirect URI mismatch**
   - Ensure redirect URLs in Supabase match exactly (including protocol and trailing slashes)
   - Check bundle ID/package name matches

2. **OAuth flow not completing**
   - Check Supabase logs for errors
   - Verify OAuth credentials are correct
   - Ensure redirect URLs are whitelisted

3. **Deep links not working (mobile)**
   - Verify `CFBundleURLSchemes` in `Info.plist` matches redirect URL scheme
   - Test deep link manually: `xcrun simctl openurl booted "com.eventyr.eventyrMobile://login-callback"`

4. **Apple Sign-In only works on physical devices**
   - Sign in with Apple requires a real device (simulator has limitations)
   - For testing, use Google sign-in on simulator

## Notes

- For mobile apps, Supabase OAuth opens in an external browser (Safari/Chrome)
- After authentication, the browser redirects back to the app via deep link
- The app's `AuthWrapper` automatically detects the new session and redirects appropriately
- OAuth metadata (full_name, etc.) is stored in user metadata during signup


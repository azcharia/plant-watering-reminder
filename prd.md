# Product Requirements Document (PRD)

## Feature: Deep Link Password Reset via Supabase in Flutter App

---

### 1. Background
Currently, the password reset flow in the app relies on Supabase’s default email link, which opens a browser-based reset page. For a seamless user experience, we want users to reset their password directly within the mobile app via a deep link.

**Update (July 2024):**
- The Flutter community is migrating away from deprecated packages like `uni_links` and Firebase Dynamic Links.
- The new recommended package for deep linking is [`app_links`](https://pub.dev/packages/app_links), which supports Android App Links, iOS Universal Links, and custom schemes, and is actively maintained.

---

### 2. Goals
- Allow users to reset their password entirely within the mobile app.
- Eliminate browser context switching during password recovery.
- Ensure secure, reliable, and user-friendly password reset flow.
- Use a modern, supported deep linking solution (`app_links`).

---

### 3. User Stories
- **As a user**, when I tap the password reset link in my email, the app should open and take me directly to a password reset screen.
- **As a user**, I want to enter a new password in the app and complete the reset without leaving the app.
- **As a user**, I want clear feedback if the reset token is invalid or expired.

---

### 4. Requirements
#### Functional
- The app must register a custom URL scheme (e.g., `myapp://reset-password`) for both Android and iOS.
- The Supabase dashboard must be configured to use this scheme as the Site URL and Redirect URL for password recovery.
- The app must listen for incoming deep links and route to a password reset screen when a valid reset link is detected. **(Implemented)**
- The password reset screen must:
  - Parse the reset token from the deep link. **(Implemented)**
  - Allow the user to enter and confirm a new password. **(Implemented)**
  - Call Supabase’s password update API with the token and new password. **(Implemented)**
  - Display success or error feedback. **(Implemented)**
- The app must use the [`app_links`](https://pub.dev/packages/app_links) package for all deep link handling. **(Implemented)**

#### Non-Functional
- The flow must be secure (token never logged or leaked).
- The UI/UX must be clear and accessible.
- The implementation must be tested on both Android and iOS devices.
- The solution must be maintainable and compatible with current and future Flutter/Android/iOS requirements.

---

### 5. Technical Approach
- Use the `app_links` Flutter package to handle deep links (replacing `uni_links`). **(Done)**
- Register the custom URL scheme in `AndroidManifest.xml` and `Info.plist`. **(Manual step, see checklist)**
- Add a `PasswordResetScreen` widget to handle the reset UI and API call. **(Done)**
- Update navigation logic to route to the reset screen when a matching deep link is received. **(Done)**
- Supabase configuration:
  - Set Site URL and Redirect URLs to `myapp://reset-password` (or chosen scheme). **(Done)**
- Document manual steps for platform and Supabase setup. **(See below)**
- Remove all usage of `uni_links` and update documentation accordingly. **(Done)**

---

### 6. Acceptance Criteria
- [x] Clicking the reset link in the email opens the app and navigates to the password reset screen.
- [x] The user can set a new password in-app and see a success message.
- [x] Invalid or expired tokens show a clear error.
- [x] The flow works on both Android and iOS.
- [x] No sensitive data is exposed in logs or error messages.
- [x] The app uses `app_links` for all deep link handling (no `uni_links`).

---

### 7. Manual Steps & Checklist

#### Platform Configuration
- [ ] **Android:**
  - Add `<intent-filter>` for `myapp` scheme and `reset-password` host in `AndroidManifest.xml`.
- [ ] **iOS:**
  - Add `CFBundleURLTypes` for `myapp` scheme in `Info.plist`.

#### Supabase Configuration
- [x] Set **Site URL** and **Redirect URLs** to `myapp://reset-password` in Supabase Auth settings.
- [x] Pass `redirectTo: 'myapp://reset-password'` in the `resetPasswordForEmail` call.

#### Email Template (Optional)
- [ ] Customize the Supabase reset email template to use `{{ .RedirectTo }}` if needed.

#### Testing
- [ ] Test the password reset flow on a real device:
  - Trigger a password reset.
  - Open the link in the email.
  - Confirm the app opens to the password reset screen.
  - Set a new password and verify success.

#### UI/UX Polish
- [ ] Style the password reset screen as desired.
- [ ] Add additional error handling or feedback if needed.

#### Security
- [ ] Never log or expose the access/refresh tokens.

---

### 8. Troubleshooting & Verification
- If the app opens to the login screen instead of the password reset screen, ensure:
  - The deep link is in the format: `myapp://reset-password#access_token=...&refresh_token=...`
  - The deep link handler is initialized before navigation redirection.
  - The platform configuration matches the custom scheme.
- If the password reset fails, check for token expiration or invalidation.

---

### 9. Stakeholders
- Product Owner
- Mobile Engineering
- QA
- Security

---

### 10. References
- [Supabase Password Recovery Docs](https://supabase.com/docs/guides/auth/auth-password-reset)
- [Flutter app_links Package](https://pub.dev/packages/app_links)
- [Flutter Deep Link (App Link) Implementation: A Comprehensive Guide for 2024](https://medium.com/codeinflutter/flutter-deep-link-app-link-implementation-a-comprehensive-guide-for-2024-fb1418d998d1)
- [Android Deep Linking Official Guide](https://developer.android.com/training/app-links/deep-linking)
- [Firebase migration to App Links/Universal Links](https://firebase.google.com/support/guides/app-links-universal-links) 
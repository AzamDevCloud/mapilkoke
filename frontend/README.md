# ToyDistrict

Flutter mobile client for the ToyDistrict Express API.

## Run

1. Start the backend so it is reachable on port `3000`.
2. From this directory, run `flutter pub get`.
3. Run `flutter run`.

The API client uses `http://192.168.1.4:3000/api` on Android and
`http://localhost:3000/api` on other platforms. The Android URL must be the
computer's local IP address and may need updating if the network changes.
For a physical device, connect the phone and computer to the same Wi-Fi. You
can also override the URL when running:

```shell
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:3000/api
```

Replace `192.168.1.10` with the computer's local IP address. Alternatively,
pass the active HTTPS development-tunnel URL ending in `/api`. The backend
must be running, and the computer firewall must allow its port.

Sign in through the buyer flow for buyer accounts. Enable **Masuk sebagai
admin** for the single store administrator account; the API role is checked
after login. JWT and the authenticated user's role are stored using
SharedPreferences.

The app only calls routes implemented by the backend. Profile information is
read from the login response because the API does not expose a profile route.

# Reading your own app without root

Since Android 7 apps accept only the certificates of the system. A debug build of your own app can accept the ones the user installs, HttpSapsan's among them. The release build does not change: Android reads `<debug-overrides>` only when the build is debuggable.

`app/src/main/res/xml/network_security_config.xml`:

```xml
<?xml version="1.0" encoding="utf-8"?>
<network-security-config>
    <debug-overrides>
        <trust-anchors>
            <certificates src="system" />
            <certificates src="user" />
        </trust-anchors>
    </debug-overrides>
</network-security-config>
```

`AndroidManifest.xml`:

```xml
<application
    android:networkSecurityConfig="@xml/network_security_config"
    ... >
```

- If the app already has this file, add only the `<debug-overrides>` block.
- Pins in this file (`<pin-set>`) do not get in the way: anchors of `<debug-overrides>` override them unless `overridePins="false"` is set. Pins in code (OkHttp's `CertificatePinner`) do: turn them off in the debug build.
- Flutter: Dart does not read this file. Bundle the saved certificate with the debug build and pass it to `SecurityContext.defaultContext.setTrustedCertificatesBytes`.

In HttpSapsan the same text is under Certificate, "Your own app", with buttons that copy it. An app that accepts the certificate has an open lock in the list of apps; a Flutter app has a question mark, since only trying tells. Either way the certificate must also be installed on the phone: until then every app is shown as metadata only.

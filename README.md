<table>
  <tr>
    <td>
      <h1>FrameX — Open Source Project</h1>
      <p><b>Android Framework Detector & APK Extractor</b></p>
      <p>
        <a href="https://play.google.com/store/apps/details?id=com.stardust.framex" target="_blank" rel="noopener noreferrer"><img src="https://img.shields.io/badge/Google_Play-Download-blue?style=for-the-badge&logo=google-play&logoColor=white"></a>
        <a href="https://flutter.dev" target="_blank" rel="noopener noreferrer"><img src="https://img.shields.io/badge/Flutter-^3.44.0-blue.svg?style=for-the-badge&logo=flutter&logoColor=white"></a>
        <a href="https://developer.android.com" target="_blank" rel="noopener noreferrer"><img src="https://img.shields.io/badge/Platform-Android-green.svg?style=for-the-badge&logo=android&logoColor=white"></a>
      </p>
      <p>
        <a href="https://developer.android.com" target="_blank" rel="noopener noreferrer"><img src="https://img.shields.io/badge/Android_Min_SDK-21+-orange.svg?style=for-the-badge&logo=android&logoColor=white"></a>
        <a href="#-100-offline--private"><img src="https://img.shields.io/badge/Privacy-Offline--First-success.svg?style=for-the-badge&logo=lock&logoColor=white"></a>
        <a href="https://github.com/srinivasan0000/framex_flutter_opensource_project/pulls" target="_blank" rel="noopener noreferrer"><img src="https://img.shields.io/badge/PRs-Welcome-brightgreen.svg?style=for-the-badge&logo=git&logoColor=white"></a>
        <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-yellow.svg?style=for-the-badge"></a>
      </p>
    </td>
    <td align="right" valign="top">
      <a href="https://play.google.com/store/apps/details?id=com.stardust.framex" target="_blank" rel="noopener noreferrer"><img src="assets/framex_logo.png" width="120" alt="FrameX Logo"></a>
      <br/>
      <br/>
      <a href="https://flutter.dev" target="_blank" rel="noopener noreferrer"><img src="assets/logos/flutter.png" width="80" alt="Flutter Logo"></a>
    </td>
  </tr>
</table>

FrameX is the ultimate, privacy-first developer utility for Android package inspection, framework detection, and APK extraction. Designed specifically for Android developers, security researchers, and technology enthusiasts, FrameX provides deep, offline-first insights into any installed application on your device—with **zero ads, zero tracking, and absolutely no internet connection required**.

---

## 📱 Screenshots

| <img src="screenshots/home_dark.png" width="180"> | <img src="screenshots/home_dark_with_flutter_filter.png" width="180"> | <img src="screenshots/app_drawer.png" width="180"> | <img src="screenshots/app_detail_page.png" width="180"> |
|:---:|:---:|:---:|:---:|
| **App List** | **Flutter Filter** | **Drawer Navigation** | **App Insights** |

| <img src="screenshots/extract_options.png" width="180"> | <img src="screenshots/pub_packages_page.png" width="180"> | <img src="screenshots/manifest_summary.png" width="180"> | <img src="screenshots/maifest_xml.png" width="180"> |
|:---:|:---:|:---:|:---:|
| **APK Extraction** | **Flutter Pub Packages** | **Manifest Specs** | **Decoded Manifest XML** |

---

## 🛡️ Key Features

*   🔍 **Advanced Framework Detection:** Instantly identify engines and platforms (Flutter, React Native, Unity, Xamarin/MAUI, Unreal Engine, Native Java/Kotlin, Cordova/Ionic).
*   📦 **Powerful APK Extractor:** Seamlessly extract base and split-APK (`.apks`) configurations and share them or save to public storage.
*   💙 **Flutter Pub Packages Inspector:** Perform deep binary scans to extract external compiled Flutter packages, versions, and public libraries.
*   📊 **App Metrics & Raw Manifest:** View detailed code/data/cache sizes, SDK specifications, and browse the decoded `AndroidManifest.xml` with built-in search.

---

## 🔒 100% Offline & Private

FrameX is built with a strict privacy-first architecture:
*   **No Internet Permission:** The `android.permission.INTERNET` permission is completely absent from the app's manifest.
*   **100% Local Scanning:** All scanning, parsing, and extraction operations are performed strictly in-memory on your device.
*   **Zero Telemetry:** No ads, no tracking SDKs, and no analytics.

### Required Permissions
1.  `QUERY_ALL_PACKAGES`: Required to list and index installed applications for framework scanning.
2.  `PACKAGE_USAGE_STATS` *(Optional)*: Used solely to calculate exact storage metrics.
3.  `WRITE_EXTERNAL_STORAGE` *(Legacy)*: Used on Android 9 and below to export extracted files to public storage.

---

## 📖 Technical Documentation

*   🧱 **[Architecture & Design](docs/ARCHITECTURE.md)**: Details the background preloader isolate, native facade model, and caching strategies.
*   🔍 **[Framework Detection Engine](docs/DETECTION.md)**: Explains the weighted signature system and how to add new framework detection rules.
*   📦 **[APK Extraction & Storage](docs/EXTRACTION.md)**: Explains split-APK compilation, MediaStore integrations, and URI persistence.

---

## ⚡ Future Scope & Key Improvements

We are actively looking to improve the utility in these key areas (contributions are welcome!):
*   🚀 **Performance & Speed:** Optimize scanning latency and loading times for devices with hundreds of installed applications.
*   🎯 **Accuracy & Detection:** Elevate framework confidence math by refining binary and file signature patterns.
*   ⚖️ **Speed/Confidence Trade-off:** Design dynamic strategies to balance deep scanning depth against UI responsiveness.
*   💡 **New Features:** Add remote Wi-Fi sharing, signature inspection details, and local metadata databases.

---

## 🤝 Contributing & Community

FrameX is open-source and built for the **Flutter Community**! We welcome and encourage contributions from developers around the world.

### Branching & PR Rules
*   **`development` Branch**: Main branch for public community contributions. All Pull Requests should target this branch.
*   **`master` Branch**: Stable branch maintained by the Maintainers.

### Contribution Workflow
1.  **Fork** the repository and create your feature/bugfix branch (e.g., `feature/awesome-improvement`).
2.  Ensure code satisfies all static checks with no warnings or lints:
    ```bash
    flutter analyze
    ```
3.  Ensure all unit/widget tests pass successfully:
    ```bash
    flutter test
    ```
4.  Submit a Pull Request targeting the `development` branch.

---

## 👤 Creator

*   **Srinivasan Ragupathy** — <a href="https://github.com/srinivasan0000" target="_blank" rel="noopener noreferrer"><img src="https://img.shields.io/badge/GitHub-181717?style=flat&logo=github&logoColor=white" alt="GitHub"></a> <a href="https://www.linkedin.com/in/srinivasan0000/" target="_blank" rel="noopener noreferrer"><img src="https://img.shields.io/badge/LinkedIn-0A66C2?style=flat&logo=linkedin&logoColor=white" alt="LinkedIn"></a> <a href="https://buymeacoffee.com/srinivasanragupathy" target="_blank" rel="noopener noreferrer"><img src="https://img.shields.io/badge/Buy_Me_a_Coffee-FFDD00?style=flat&logo=buy-me-a-coffee&logoColor=black" alt="Buy Me a Coffee"></a>

---

## 👥 Maintainers

*   *Currently maintained solely by the Creator.*

---

## 🤝 Contributors

*   *No external contributors yet. We are open for contributions! Feel free to submit your first Pull Request.*

---

## 📱 Try Our Other Apps

Explore more tools and applications built by the developer on the Google Play Store:

| <a href="https://play.google.com/store/apps/details?id=com.stardust.InstaSky" target="_blank" rel="noopener noreferrer"><img src="assets/my_app_logo/InstaSkyLogo.webp" width="80" style="border-radius: 16px;"><br/><b>InstaSky</b></a> | <a href="https://play.google.com/store/apps/details?id=com.stardust.stellaris" target="_blank" rel="noopener noreferrer"><img src="assets/my_app_logo/stellaris_logo.png" width="80" style="background-color: #000000; border-radius: 16px;"><br/><b>Stellaris</b></a> | <a href="https://play.google.com/store/apps/details?id=com.stardust.periodicTablePro" target="_blank" rel="noopener noreferrer"><img src="assets/my_app_logo/periodic_table_logo.png" width="80" style="background-color: #1D1F27; border-radius: 16px;"><br/><b>Periodic Table</b></a> | <a href="https://play.google.com/store/apps/developer?id=%C5%A0tardust" target="_blank" rel="noopener noreferrer"><table width="80" height="80" style="background-color: #2D2D2D; border-radius: 16px; border-collapse: collapse; display: inline-table;"><tr><td align="center" valign="middle" style="color: #FFFFFF; font-weight: bold; font-family: sans-serif; font-size: 14px;">More<br/>Apps</td></tr></table></a><br/><a href="https://play.google.com/store/apps/developer?id=%C5%A0tardust" target="_blank" rel="noopener noreferrer"><b>Others</b></a> |
|:---:|:---:|:---:|:---:|
| Sky & Celestial Tracker | Interactive Space Browser | Complete Chemical Inspector | More Apps & Utilities |

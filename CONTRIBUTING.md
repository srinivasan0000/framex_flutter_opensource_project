# Contributing to FrameX

Thank you for your interest in contributing to FrameX! We welcome contributions from developers of all skill levels to help make this open-source project better.

Please take a moment to review this document before submitting your first contribution.

---

## 🛠️ Local Environment Setup

To set up the project locally:

1.  **Prerequisites**: Ensure you have Flutter installed on your machine.
    *   Target Flutter SDK version: `^3.44.0`
    *   Target Android SDK version: Min SDK `21`, Target/Compile SDK `35`
2.  **Fork the Repository**: Fork the repository to your own GitHub account.
3.  **Clone the Repository**:
    ```bash
    git clone https://github.com/YOUR_USERNAME/framex_flutter_opensource_project.git
    cd framex_flutter_opensource_project
    ```
4.  **Install Dependencies**:
    ```bash
    flutter pub get
    ```

---

## 🌿 Branching Strategy

Our project uses the following branch structure:
*   **`development`**: The main integration branch for community contributions. **All Pull Requests must target the `development` branch.**
*   **`master`**: The stable branch maintained by the project maintainers.
*   **`my_deployment`**: Private deployment branch used by the creator for releases.

---

## 📝 Rules & Guidelines

To maintain code quality, your contribution must satisfy these conditions before it can be merged:

### 1. Zero Lint Warnings
We enforce strict static analysis and riverpod guidelines. Run the analyzer and ensure it returns **No issues found**:
```bash
flutter analyze
```

### 2. Passing Test Suite
Ensure that all unit and widget tests run and pass successfully:
```bash
flutter test
```

### 3. Architecture & Separation
*   Keep business logic inside ViewModels / Notifiers.
*   Widgets should only consume state and trigger viewmodel/notifier methods.
*   Never write sensitive values or local keystores into source files. Use `docs/SECRETS.md` template guidelines for local overrides.

---

## 🚀 How to Submit a Pull Request

1.  Create a branch on your fork named descriptively (e.g., `feature/awesome-improvement` or `bugfix/issue-123`).
2.  Commit your changes with clear, descriptive commit messages.
3.  Push the branch to your fork on GitHub.
4.  Open a Pull Request from your fork's branch to the **`development`** branch of the upstream repository.
5.  Wait for feedback and code review from the maintainers!

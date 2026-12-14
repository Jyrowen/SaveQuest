
# SaveQuest

**Save smarter. Build habits. Reach your goals.**

SaveQuest is a gamified personal savings management application developed using Flutter and Dart. It helps users manage their savings, track financial goals, develop consistent saving habits, and visualize their financial progress.

## Features

### Account and Profile
- Local account registration and authentication
- Profile creation and editing
- Persistent user sessions
- Demo Saver account for exploring the application

### Savings Management
- Record deposits and withdrawals
- Edit and delete transactions
- View transaction details and filtered history
- Track total, available, and allocated savings
- Philippine peso formatting with centavo precision

### Savings Goals
- Create and edit personalized savings goals
- Monitor goal progress and target dates
- Pause, resume, and archive goals
- Allocate and release existing savings
- View goal transactions and allocation history

### Smart Savings
- Goal-based savings recommendations
- Percentage-based allocation strategies
- Balanced, Focused, Flexible, and custom allocation plans
- Manual round-up savings calculator
- Savings growth visualization
- Savings distribution visualization
- Deposit and withdrawal comparison

### Gamification
- Daily, weekly, and milestone quests
- Experience points and level progression
- Achievement badges
- Savings habit tracking and rewards

## Technologies Used

| Technology | Purpose |
|---|---|
| Flutter | Application development |
| Dart | Programming language |
| Provider | State management |
| SharedPreferences | Local data persistence |
| Cryptography | Local password hashing |
| Figma | UI/UX design and prototyping |
| Git and GitHub | Version control |

## Project Structure

```text
savequest/
├── android/       Android platform configuration
├── web/           Web platform configuration
├── lib/
│   ├── data/      Data models and repositories
│   ├── screens/   Application screens
│   ├── state/     Application state management
│   ├── theme/     Visual design system
│   ├── utils/     Shared utilities
│   └── widgets/   Reusable UI components
├── test/          Automated tests
├── docs/          Project specifications and design references
└── pubspec.yaml   Project configuration
```

## Getting Started

### Prerequisites

- Flutter SDK
- Dart SDK
- Git
- Google Chrome for web testing
- Android SDK for native Android builds

### Installation

Clone the repository:

```bash
git clone https://github.com/Jyrowen/savequest.git
cd savequest
flutter pub get
```

Run the application using Chrome:

```bash
flutter run -d chrome
```

### Testing

```bash
flutter analyze
flutter test
```

## UI/UX Design

SaveQuest uses a cream-and-gold visual identity with a mobile-first layout, consistent typography, and reusable interface components.

- [Figma Design](https://www.figma.com/design/iWvScHp98Sae2gpqntOf5w/Mobile-Dev-Finals?node-id=0-1)

## Project Status

The application has undergone functional testing, automated testing, and usability refinements using Flutter's web target. Native Android build and device verification remain pending.

## Important Notice

SaveQuest is an academic prototype for personal savings tracking. It does not connect to banks, process real financial transactions, or transfer actual money. Financial records are entered manually and stored locally.

## Developer

**Jay-Roween B. Bumatay**

Mobile Development — Final Project

December 2026

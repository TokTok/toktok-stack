# TokTok stack

This repository contains git submodules for all directly supported Tox-related
repositories. This ensures that any changes made to any of the submodules are
always compatible in the snapshot taken by toktok-stack. Before a toxcore
release, toktok-stack must cleanly build with the latest `master` commit in
`c-toxcore`. Clients, bindings, and support programs must always pass all tests
in this snapshot. We don't guarantee security of the snapshot, merely
interoperability, so don't rely on the security or even error-freeness of
anything here. If you need that, use released versions of the submodules
themselves.

## Tox Clients

|                   | [qTox]  | [toxic]                         | [bTox]                 | [hTox]                | [toxxi]                         | [Go Tox] | [PyTox]      | [kTox]             | [JS Tox]              |
| ----------------- | ------- | ------------------------------- | ---------------------- | --------------------- | ------------------------------- | -------- | ------------ | ------------------ | --------------------- |
| Written in        | C++, Qt | C, ncurses                      | Dart, Flutter          | Haskell, Hatter       | Rust, ratatui                   | Go, Gio  | Python, Kivy | Kotlin, Compose    | TypeScript, NitroUI   |
| **Platforms**     |         |                                 |                        |                       |                                 |          |              |                    |                       |
| Linux             | ✓       | ✓                               | ✓                      | ✓                     | ✓                               | ✓        | ✓            | ✓                  | ✗                     |
| Windows           | ✓       | ✗                               | ✓                      | ✗                     | ✗                               | ✗        | ✗            | ✗                  | ✗                     |
| macOS             | ✓       | ✓                               | ✓                      | ✗                     | ✗                               | ✗        | ✗            | ✗                  | ✗                     |
| Android           | ✓       | ✓                               | ✓                      | ✓                     | ✓                               | ✓        | ✓            | ✓                  | ✓                     |
| iOS               | ✗       | ✗                               | ✓                      | ✗                     | ✗                               | ✗        | ✗            | ✗                  | ✗                     |
| Web               | ✓       | ✗                               | ✓                      | ✓                     | ✗                               | ✗        | ✗            | ✗                  | ✗                     |
| Terminal          | ✗       | ✓                               | ✗                      | ✓                     | ✓                               | ✗        | ✗            | ✗                  | ✗                     |
| **Features**      |         |                                 |                        |                       |                                 |          |              |                    |                       |
| Messages, history | ✓       | history if logging on           | ✓                      | ✓                     | ✓                               | ✓        | ✓            | ✓                  | ✓                     |
| Replies           | ✓       | ✗                               | ✓                      | ✓                     | ✗                               | ✗        | ✗            | ✓                  | ✓                     |
| Links open        | ✓       | by the terminal, not on Android | ✓                      | from the message menu | by the terminal, not on Android | ✗        | ✗            | ✓                  | from the message menu |
| Groups (NGC)      | ✓       | ✓                               | ✓                      | ✓                     | ✓                               | ✓        | ✓            | ✓                  | ✓                     |
| Conferences       | ✓       | ✓                               | through a linked toxxi | text only             | ✓                               | ✓        | ✗            | text only          | text only             |
| File transfers    | ✓       | app storage only on Android     | not on web             | ✓                     | ✓                               | ✓        | ✓            | ✓                  | ✓                     |
| Avatars           | ✓       | send only                       | ✓                      | ✓                     | for linked devices              | ✓        | ✓            | ✓                  | ✓                     |
| Audio calls       | ✓       | ✓                               | not on web             | not in the terminal   | for linked devices              | ✓        | ✓            | ✓                  | ✓                     |
| Video calls       | ✓       | ✓                               | not on web             | not in the terminal   | for linked devices              | ✓        | ✓            | ✓                  | ✓                     |
| Conference calls  | ✓       | ✓                               | ✗                      | ✗                     | ✗                               | ✗        | ✗            | ✗                  | ✗                     |
| Notifications     | ✓       | not on Android                  | Android only           | not on web            | Android only                    | ✓        | ✓            | Android only       | ✓                     |
| Encrypted storage | ✓       | profile, not logs               | not on web             | not on web            | ✗                               | ✓        | ✗            | Android only       | ✗                     |
| Several profiles  | ✓       | one per run (one on Android)    | ✓                      | ✓                     | one per run                     | ✓        | ✓            | ✓                  | ✓                     |
| Linked devices    | ✗       | ✗                               | ✓                      | ✓                     | ✓ (home or device)              | ✗        | ✗            | ✓ (home or device) | device only           |

[qtox]: qtox
[toxic]: toxic
[btox]: btox
[htox]: htox
[toxxi]: rs-toxcore-c/apps/toxxi
[go tox]: go-toxcore-c/apps/client
[pytox]: py_toxcore_c/apps/client
[ktox]: jvm-toxcore-c/apps/client
[js tox]: https://github.com/TokTok/js-toxcore-c/tree/master/apps/client

## Android clients

The Android apps on our bindings should be roughly the same to use. This table
compares them.

|                                    | [hTox]                              | [bTox]                              | [kTox]                              | [Go Tox]           | [PyTox]               | [JS Tox]                            |
| ---------------------------------- | ----------------------------------- | ----------------------------------- | ----------------------------------- | ------------------ | --------------------- | ----------------------------------- |
| **Chats**                          |                                     |                                     |                                     |                    |                       |                                     |
| Friends and groups                 | one list                            | one list                            | one list                            | one list           | one list              | two lists                           |
| Older messages                     | while scrolling                     | while scrolling                     | while scrolling                     | while scrolling    | while scrolling       | with a button                       |
| Day headings                       | ✓                                   | ✓                                   | ✓                                   | ✓                  | ✓                     | ✓                                   |
| Unread counts and previews         | ✓                                   | ✓                                   | ✓                                   | ✓                  | ✓                     | ✓                                   |
| Typing in friend chats             | ✓                                   | ✓                                   | ✓                                   | ✓                  | ✓                     | ✓                                   |
| Away/busy in the list              | ✗                                   | ✗                                   | ✓                                   | ✓                  | ✓                     | ✓                                   |
| Set own away/busy                  | ✓                                   | ✗                                   | ✓                                   | ✓                  | ✓                     | ✓                                   |
| Friend nicknames                   | ✗                                   | ✗                                   | ✓                                   | ✓                  | ✗                     | ✓                                   |
| Mute a chat                        | ✓                                   | ✓                                   | ✓                                   | ✗                  | ✗                     | ✓                                   |
| Search chats or messages           | ✗                                   | ✗                                   | ✗                                   | ✗                  | ✗                     | ✗                                   |
| Block friends                      | ✗                                   | ✗                                   | ✗                                   | ✗                  | ✗                     | ✗                                   |
| **Messages**                       |                                     |                                     |                                     |                    |                       |                                     |
| Long messages split to fit         | ✓                                   | ✓                                   | ✓                                   | ✓                  | ✓                     | ✓                                   |
| Pictures in the chat               | ✓                                   | ✓                                   | ✓                                   | ✓                  | ✓                     | ✓                                   |
| /me actions                        | receive only                        | ✓                                   | ✓                                   | ✓                  | ✓                     | ✓                                   |
| Delivery marks                     | waiting, sent, delivered            | waiting, sent, delivered            | waiting, delivered                  | waiting, delivered | waiting, delivered    | waiting, sent, delivered            |
| Time shown                         | last of a run                       | last of a run                       | last of a run                       | every message      | every message         | last of a run                       |
| Replies                            | ✓                                   | ✓                                   | ✓                                   | ✗                  | ✗                     | ✓                                   |
| Swipe to reply                     | ✗                                   | ✓                                   | ✓                                   | ✗                  | ✗                     | ✗                                   |
| Jump to a quoted message           | ✗                                   | ✗                                   | ✓                                   | ✗                  | ✗                     | ✗                                   |
| Forward                            | to friends                          | ✓                                   | ✓                                   | ✗                  | ✗                     | ✓                                   |
| Copy                               | ✓                                   | ✓                                   | ✓                                   | ✗                  | text selection        | ✓                                   |
| Select several                     | ✓                                   | ✓                                   | ✓                                   | ✗                  | ✗                     | ✓                                   |
| Message info                       | ✓                                   | ✓                                   | ✓                                   | ✗                  | ✗                     | ✓                                   |
| Links open                         | from the message menu               | ✓                                   | ✓                                   | ✗                  | ✗                     | from the message menu               |
| Big emoji-only messages            | friends only                        | one emoji only                      | ✓                                   | ✗                  | ✗                     | ✓                                   |
| Drafts kept                        | ✓                                   | ✓                                   | ✓                                   | ✗                  | until it closes       | ✓                                   |
| Delete messages                    | ✗                                   | ✗                                   | ✗                                   | ✗                  | ✗                     | ✗                                   |
| **Files**                          |                                     |                                     |                                     |                    |                       |                                     |
| Send files                         | friends and groups                  | friends only                        | friends and groups                  | friends only       | friends only          | friends only                        |
| Receive files                      | ask, or auto by size                | ask, or auto by size                | ask, or auto by size                | ask                | ask                   | ask, or auto by size                |
| Pause transfers                    | group downloads                     | ✗                                   | friend files                        | ✓                  | ✗                     | ✗                                   |
| Received files                     | open                                | open                                | save, open                          | save               | save, open            | save, open                          |
| Picture from the camera            | ✓                                   | ✓                                   | ✓                                   | ✗                  | ✗                     | ✓                                   |
| Transfers go on after reconnecting | ✓                                   | ✓                                   | ✓                                   | ✓                  | ✓                     | ✓                                   |
| Share into the app                 | ✗                                   | ✗                                   | ✗                                   | ✗                  | ✗                     | ✓                                   |
| **Groups**                         |                                     |                                     |                                     |                    |                       |                                     |
| Create, invite                     | ✓                                   | ✓                                   | ✓                                   | ✓                  | ✓                     | ✓                                   |
| Roles                              | ✓                                   | ✓                                   | ✓                                   | ✓                  | ✓                     | ✓                                   |
| Private messages                   | ✓                                   | ✓                                   | ✓                                   | ✓                  | receive only          | ✓                                   |
| Ignore a peer                      | ✗                                   | ✗                                   | ✓                                   | ✓                  | ✗                     | ✓                                   |
| Conferences                        | text only                           | through a linked toxxi              | text only                           | text only          | ✗                     | text only                           |
| Notifications                      | all, or mentions                    | all, or mentions                    | all, or mentions                    | mentions           | mentions, private     | all, or mentions                    |
| **Calls**                          |                                     |                                     |                                     |                    |                       |                                     |
| Audio and video calls              | ✓                                   | ✓                                   | ✓                                   | ✓                  | ✓                     | ✓                                   |
| Rings over the lock screen         | ✓                                   | ✓                                   | ✓                                   | notification only  | ✓                     | ✓                                   |
| Audio output                       | earpiece, speaker, wired, Bluetooth | earpiece, speaker, wired, Bluetooth | earpiece, speaker, wired, Bluetooth | speaker only       | earpiece, speaker     | earpiece, speaker, wired, Bluetooth |
| Switch camera                      | ✓                                   | ✓                                   | ✓                                   | front only         | ✓                     | ✓                                   |
| Calls tab                          | ✓                                   | ✓                                   | ✓                                   | ✗                  | ✗                     | ✗                                   |
| **Background**                     |                                     |                                     |                                     |                    |                       |                                     |
| Stays connected                    | ✓                                   | ✓                                   | ✓                                   | ✓                  | ✓                     | ✓                                   |
| Starts at boot                     | ✓                                   | ✓                                   | ✓                                   | ✓                  | ✓                     | ✗                                   |
| Notifications open the chat        | ✓                                   | ✓                                   | ✓                                   | ✓                  | ✓                     | ✓                                   |
| Reply from a notification          | ✗                                   | ✗                                   | ✗                                   | ✗                  | ✗                     | ✗                                   |
| **Network**                        |                                     |                                     |                                     |                    |                       |                                     |
| Proxy                              | ✓                                   | ✓                                   | ✓                                   | ✓                  | ✗                     | ✓                                   |
| Own bootstrap nodes                | ✗                                   | ✗                                   | ✓                                   | ✓                  | ✗                     | ✓                                   |
| UDP, IPv6, LAN switches            | ✓                                   | ✓                                   | ✓                                   | ✓                  | ✓                     | ✓                                   |
| Built-in bootstrap nodes           | ✓                                   | ✓                                   | ✓                                   | ✓                  | ✓                     | ✓                                   |
| **Profiles**                       |                                     |                                     |                                     |                    |                       |                                     |
| Own QR code                        | ✓                                   | ✓                                   | ✓                                   | ✓                  | ✓                     | ✓                                   |
| Own avatar                         | ✓                                   | ✓                                   | ✓                                   | ✓                  | ✓                     | ✓                                   |
| Scan QR codes                      | ✗                                   | ✗                                   | ✗                                   | ✗                  | ✗                     | ✗                                   |
| Share the Tox ID to other apps     | ✗                                   | ✗                                   | ✗                                   | ✗                  | ✗                     | ✓                                   |
| Encrypted storage                  | key in the keystore                 | key in the keystore                 | key in the keystore                 | password           | ✗                     | ✗                                   |
| Several profiles                   | all online at once                  | all online at once                  | all online at once                  | all online at once | all online at once    | all online at once                  |
| Export, import                     | ✓                                   | encrypted backups                   | .tox files                          | .tox files         | ✗                     | .tox files                          |
| Delete a profile                   | ✓                                   | ✓                                   | ✓                                   | ✓                  | ✓                     | ✓                                   |
| **Look**                           |                                     |                                     |                                     |                    |                       |                                     |
| Theme                              | follows the system                  | dark only                           | follows the system                  | light or dark      | system, light or dark | follows the system                  |
| Wallpaper colours                  | ✗                                   | ✗                                   | ✓                                   | ✗                  | ✗                     | ✗                                   |
| Languages                          | English                             | 16                                  | English                             | English            | English               | English                             |
| Text size                          | ✗                                   | ✗                                   | ✓                                   | ✓                  | ✗                     | ✗                                   |
| **Formats and sync**               |                                     |                                     |                                     |                    |                       |                                     |
| Linked devices (toxsync)           | ✓                                   | ✓                                   | home or device                      | ✗                  | ✗                     | device only                         |
| Tox.Share files                    | in groups                           | ✗                                   | in groups                           | ✗                  | ✗                     | ✗                                   |
| Locations                          | friends only                        | ✓                                   | ✓                                   | ✗                  | ✗                     | ✓                                   |
| Relay-bot names                    | ✓                                   | ✓                                   | ✓                                   | ✗                  | ✗                     | ✗                                   |
| Hide after a zero byte             | ✓                                   | ✓                                   | ✓                                   | ✗                  | ✓                     | ✓                                   |
| Pictures sent as QOI               | ✓                                   | ✓                                   | ✓                                   | ✗                  | ✗                     | ✗                                   |

hTox also has a debug screen and runs on either Tox library (hs-toxcore or
c-toxcore), which the others don't need.

## Dev Containers

![YouCompleteMe](tools/built/dev/vim.png)

See [dev containers](tools/built/dev) for details.

## Downloading

To download the TokTok stack, use `git`:

```sh
git clone --recursive https://github.com/TokTok/toktok-stack
```

## Configuring

You may pass a compiler config for additional compiler-specific warnings and
optimisations. If you use Clang (default on OSX), pass `--config=clang`. If you
use GCC, pass `--config=gcc`. On Windows, you don't need any compiler flag
because we assume it's MSVC.

There are also `--config=release` and `--config=debug` and more. See `.bazelrc`
in this repository for more config flags you can pass. If you're using the
Docker build, then `--config=asan`, `tsan`, `msan`, and `ubsan` are
also available.

We recommend copying `.bazelrc.local.example` to `.bazelrc.local` and
customising it according to the comments in that file.

## Building

After installing prerequisites (instructions below), run the following command
in the `toktok-stack` directory:

```sh
bazel build //...
```

### Installing prerequisites

To build the stack, first you need to install some software. This guide assumes
an installation of Debian GNU/Linux version 9 and that you are in the
`toktok-stack` directory. There is partial support for macOS and FreeBSD, but
not all targets can be built on those systems.

#### Bazel

Install the latest version of
[Bazel](https://github.com/bazelbuild/bazel/releases), e.g.:

```sh
wget https://github.com/bazelbuild/bazel/releases/download/4.2.1/bazel_4.2.1-linux-x86_64.deb
sudo dpkg -i bazel_4.2.1-linux-x86_64.deb
```

On OSX:

```sh
brew install bazel
```

On FreeBSD:

```sh
sudo pkg install bazel
```

On Windows:

```sh
choco install bazel
```

#### Qt5

To build Qt-based binaries such as `qtox`, you need an installation of Qt
development headers and libraries and tools.

```sh
sudo apt install qttools5-dev qttools5-dev-tools libqt5svg5-dev
```

On OSX:

```sh
brew install qt
```

On FreeBSD:

```sh
sudo pkg install qt5
```

On Windows:

```sh
choco install qt
```

If your Qt installation doesn't live in a standard location, make changes to the
detector script in `tools/workspace/qt.bzl` and consider sending us a pull
request. If your version of Qt is different, edit `WORKSPACE` and adjust it in
the `qt_repository` declaration.

#### Extra development packages

Some libraries have not yet been imported into `third_party`, so must be
installed on the system.

For `//qtox`:

```sh
sudo apt install libasound2-dev libxss-dev
```

For `//toxic`:

```sh
sudo apt install libxss-dev
```

On OSX (for both `qtox` and `toxic`):

```sh
brew install ncurses
```

On FreeBSD:

```sh
sudo pkg install ncurses
```

Note that toxic also needs Python 3. See the section on Python for how to
install its development files.

#### Python

To build `py-toxcore-c` and other programs using Python FFI, you need Python
development headers. `py-toxcore-c` and `toxic` both need Python 3. Any of 3.5,
3.6, or 3.7 works.

```sh
sudo apt install python3.5-dev
```

On FreeBSD:

```sh
sudo pkg install python3
```

#### Native javacpp libraries

Streambot needs native libraries that need to be downloaded from Maven.

```sh
wget https://repo1.maven.org/maven2/org/bytedeco/javacpp-presets/ffmpeg/3.4.1-1.4/ffmpeg-3.4.1-1.4-linux-x86_64.jar -O third_party/javacpp/ffmpeg/jar/ffmpeg-3.4.1-1.4-linux-x86_64.jar
wget https://repo1.maven.org/maven2/org/bytedeco/javacpp-presets/opencv/3.4.0-1.4/opencv-3.4.0-1.4-linux-x86_64.jar -O third_party/javacpp/opencv/jar/opencv-3.4.0-1.4-linux-x86_64.jar
```

## Troubleshooting

### Xcode version must be specified to use an Apple CROSSTOOL

Try running the following:

```sh
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -license
bazel clean --expunge
```

See
[this](https://github.com/bazelbuild/bazel/issues/4314#issuecomment-370172472)
GitHub comment or [this](https://stackoverflow.com/a/46460129) stackoverflow
answer for more details.

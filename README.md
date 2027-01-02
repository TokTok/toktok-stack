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

|                             | [qTox]                                  | [toxic]                         | [bTox]                   | [hTox]                   | [toxxi]                  | [rTox]         | [Go Tox]           | [PyTox]               | [kTox]                 | [JS Tox]                 |
| --------------------------- | --------------------------------------- | ------------------------------- | ------------------------ | ------------------------ | ------------------------ | -------------- | ------------------ | --------------------- | ---------------------- | ------------------------ |
| **Built with**              |                                         |                                 |                          |                          |                          |                |                    |                       |                        |                          |
| Language                    | C++                                     | C                               | Dart                     | Haskell                  | Rust                     | Rust           | Go                 | Python                | Kotlin                 | TypeScript               |
| UI                          | Qt                                      | ncurses                         | Flutter                  | Hatter                   | ratatui                  | Blinc          | Gio                | Kivy                  | Compose                | NitroUI                  |
| Tox library                 | c-toxcore                               | c-toxcore                       | c-toxcore                | hs, c or lean-toxcore    | c-toxcore                | c-toxcore      | c-toxcore          | c-toxcore             | c-toxcore              | c-toxcore                |
| **Platforms**               |                                         |                                 |                          |                          |                          |                |                    |                       |                        |                          |
| Linux                       | ✓                                       | ✓                               | ✓                        | ✓                        | ✓                        | ✓              | ✓                  | ✓                     | ✓                      | ✗                        |
| Windows                     | ✓                                       | ✗                               | ✓                        | ✗                        | ✗                        | ✗              | ✗                  | ✗                     | ✗                      | ✗                        |
| macOS                       | ✓                                       | ✓                               | ✓                        | ✗                        | ✗                        | ✗              | ✗                  | ✗                     | ✗                      | ✗                        |
| Android                     | ✓                                       | ✓                               | ✓                        | ✓                        | ✗                        | ✓              | ✓                  | ✓                     | ✓                      | ✓                        |
| iOS                         | ✗                                       | ✗                               | ✓                        | ✓                        | ✗                        | ✗              | ✗                  | ✗                     | ✗                      | ✗                        |
| Web                         | ✓                                       | ✗                               | ✓                        | ✓                        | ✗                        | ✗              | ✗                  | ✗                     | ✗                      | ✗                        |
| Terminal                    | ✗                                       | ✓                               | ✗                        | ✓                        | ✓                        | ✗              | ✗                  | ✗                     | ✗                      | ✗                        |
| **Chats**                   |                                         |                                 |                          |                          |                          |                |                    |                       |                        |                          |
| Friends and groups          | one list                                | tabs                            | one list                 | one list                 | one list, in sections    | one list       | one list           | one list              | one list               | two lists                |
| Older messages              | while scrolling, all at once on Android | via /log, last 700 lines        | while scrolling          | while scrolling          | all at once              | all at once    | while scrolling    | while scrolling       | while scrolling        | with a button            |
| Day headings                | ✓                                       | ✗                               | ✓                        | ✓                        | ✗                        | ✗              | ✓                  | ✓                     | ✓                      | ✓                        |
| Unread counts and previews  | Android only                            | counts, no previews             | ✓                        | ✓                        | counts, no previews      | ✓              | ✓                  | ✓                     | ✓                      | ✓                        |
| Typing in friend chats      | ✓                                       | ✓                               | ✓                        | ✓                        | ✓                        | ✗              | ✓                  | ✓                     | ✓                      | ✓                        |
| Away/busy in the list       | ✓                                       | ✓                               | ✗                        | ✓                        | ✗                        | ✗              | ✓                  | ✓                     | ✓                      | ✓                        |
| Set own away/busy           | ✓                                       | ✓                               | ✗                        | ✓                        | ✓                        | ✗              | ✓                  | ✓                     | ✓                      | ✓                        |
| Friend nicknames            | ✓                                       | in the config file              | ✗                        | ✓                        | ✗                        | ✗              | ✓                  | ✗                     | ✓                      | ✓                        |
| Mute a chat                 | ✗                                       | ✗                               | ✓                        | ✓                        | ✗                        | ✗              | ✗                  | ✗                     | ✓                      | ✓                        |
| Search chats or messages    | chat names, one chat's messages         | ✗                               | ✗                        | ✗                        | chat names               | ✗              | ✗                  | ✗                     | ✗                      | ✗                        |
| Block friends               | ✗                                       | ✓                               | ✗                        | ✗                        | ✗                        | ✗              | ✗                  | ✗                     | ✗                      | ✗                        |
| **Messages**                |                                         |                                 |                          |                          |                          |                |                    |                       |                        |                          |
| Long messages split to fit  | ✓                                       | ✗                               | ✓                        | ✓                        | ✓                        | ✓              | ✓                  | ✓                     | ✓                      | ✓                        |
| Pictures in the chat        | ✓                                       | ✗                               | ✓                        | ✓                        | ✗                        | ✗              | ✓                  | ✓                     | ✓                      | ✓                        |
| /me actions                 | ✓                                       | ✓                               | ✓                        | ✓                        | ✓                        | ✗              | ✓                  | ✓                     | ✓                      | ✓                        |
| Delivery marks              | waiting, delivered                      | waiting                         | waiting, sent, delivered | waiting, sent, delivered | waiting, sent, delivered | ✗              | waiting, delivered | waiting, delivered    | waiting, delivered     | waiting, sent, delivered |
| Time shown                  | every message                           | every message                   | last of a run            | last of a run            | first of a run           | every message  | every message      | every message         | last of a run          | last of a run            |
| Replies                     | as a quote                              | ✗                               | ✓                        | ✓                        | ✗                        | ✗              | ✗                  | ✗                     | ✓                      | ✓                        |
| Jump to a quoted message    | ✗                                       | ✗                               | ✗                        | ✓                        | ✗                        | ✗              | ✗                  | ✗                     | ✓                      | ✗                        |
| Forward                     | ✗                                       | ✗                               | ✓                        | to friends               | ✗                        | ✗              | ✗                  | ✗                     | ✓                      | ✓                        |
| Copy                        | ✓                                       | by the terminal, not on Android | ✓                        | ✓                        | by the terminal          | ✗              | ✗                  | text selection        | ✓                      | ✓                        |
| Select several              | desktop only, to copy                   | ✗                               | ✓                        | ✓                        | ✗                        | ✗              | ✗                  | ✗                     | ✓                      | ✓                        |
| Message info                | ✗                                       | ✗                               | ✓                        | ✓                        | ✗                        | ✗              | ✗                  | ✗                     | ✓                      | ✓                        |
| Links open                  | ✓                                       | by the terminal, not on Android | ✓                        | ✓                        | by the terminal          | ✗              | ✗                  | ✗                     | ✓                      | from the message menu    |
| Big emoji-only messages     | ✗                                       | ✗                               | one emoji only           | friends only             | ✗                        | ✗              | ✗                  | ✗                     | ✓                      | ✓                        |
| Drafts kept                 | desktop only, until it closes           | until the tab closes            | ✓                        | ✓                        | one input for all chats  | ✗              | ✗                  | until it closes       | ✓                      | ✓                        |
| Delete messages             | ✗                                       | ✗                               | ✗                        | ✗                        | ✗                        | ✗              | ✗                  | ✗                     | ✗                      | ✗                        |
| **Files**                   |                                         |                                 |                          |                          |                          |                |                    |                       |                        |                          |
| Send files                  | friends only                            | friends only                    | friends only, not on web | friends and groups       | friends only             | friends only   | friends only       | friends only          | friends and groups     | friends only             |
| Receive files               | ask, or auto by size                    | ask, or auto per friend         | ask, or auto by size     | ask, or auto by size     | ask                      | ask            | ask                | ask                   | ask, or auto by size   | ask, or auto by size     |
| Pause transfers             | friend files                            | ✗                               | ✗                        | group downloads          | ✓                        | ✗              | ✓                  | ✗                     | friend files           | ✗                        |
| Received files              | save, open                              | saved to a folder               | open                     | open                     | in Downloads             | in Downloads   | save               | save, open            | save, open             | save, open               |
| Resume after reconnecting   | ✗                                       | ✓                               | ✓                        | ✓                        | by hand                  | ✗              | ✓                  | ✓                     | ✓                      | ✓                        |
| Avatars                     | ✓                                       | send only                       | ✓                        | ✓                        | for linked devices       | ✓              | ✓                  | ✓                     | ✓                      | ✓                        |
| **Groups**                  |                                         |                                 |                          |                          |                          |                |                    |                       |                        |                          |
| Create, invite              | ✓                                       | ✓                               | ✓                        | ✓                        | ✓                        | ✓              | ✓                  | ✓                     | ✓                      | ✓                        |
| Join by chat ID             | ✓                                       | ✓                               | ✓                        | ✓                        | ✓                        | ✓              | ✓                  | ✓                     | ✓                      | ✓                        |
| Roles                       | ✓                                       | ✓                               | ✓                        | ✓                        | show only                | ✗              | ✓                  | ✓                     | ✓                      | ✓                        |
| Kick                        | ✓                                       | ✓                               | ✓                        | ✓                        | ✗                        | ✗              | ✓                  | ✓                     | ✓                      | ✓                        |
| Topic                       | ✓                                       | change, lock                    | ✓                        | ✓                        | change, not lock         | ✗              | ✓                  | ✓                     | ✓                      | ✓                        |
| Password and privacy        | ✓                                       | ✓                               | ✓                        | ✓                        | ✗                        | ✗              | ✓                  | ✓                     | ✓                      | ✓                        |
| Private messages            | ✓                                       | via /whisper                    | ✓                        | ✓                        | ✓                        | ✗              | ✓                  | receive only          | ✓                      | ✓                        |
| Ignore a peer               | desktop only                            | ✓                               | ✗                        | ✗                        | ✓                        | ✗              | ✓                  | ✗                     | ✓                      | ✗                        |
| Notifications               | all, or mentions                        | mentions, private               | all, or mentions         | all, or mentions         | ✗                        | all            | mentions           | mentions, private     | all, or mentions       | all, or mentions         |
| **Conferences**             |                                         |                                 |                          |                          |                          |                |                    |                       |                        |                          |
| Conferences                 | text and audio                          | text and audio                  | through a linked toxxi   | text only                | text only                | text only      | text only          | ✗                     | text only              | text only                |
| **Calls**                   |                                         |                                 |                          |                          |                          |                |                    |                       |                        |                          |
| Audio calls                 | ✓                                       | ✓                               | not on web               | not in the terminal      | for linked devices       | ✓              | ✓                  | ✓                     | ✓                      | ✓                        |
| Video calls                 | ✓                                       | ✓                               | not on web               | not in the terminal      | for linked devices       | ✓              | ✓                  | ✓                     | ✓                      | ✓                        |
| Switch camera               | ✓                                       | via /svdev                      | ✓                        | ✓                        | ✗                        | ✗              | front only         | ✓                     | ✓                      | ✓                        |
| Calls tab                   | ✗                                       | ✗                               | ✓                        | ✓                        | ✗                        | ✗              | ✗                  | ✗                     | ✓                      | ✗                        |
| **Notifications**           |                                         |                                 |                          |                          |                          |                |                    |                       |                        |                          |
| Notifications               | ✓                                       | not on Android                  | Android only             | not on web               | ✗                        | Android only   | ✓                  | ✓                     | Android only           | ✓                        |
| Notifications open the chat | Android only                            | ✗                               | ✓                        | ✓                        | ✗                        | ✓              | ✓                  | ✓                     | ✓                      | ✓                        |
| Reply from a notification   | Android only                            | ✗                               | ✗                        | ✗                        | ✗                        | ✗              | ✗                  | ✗                     | ✗                      | ✗                        |
| **Network**                 |                                         |                                 |                          |                          |                          |                |                    |                       |                        |                          |
| Proxy                       | ✓                                       | ✓                               | ✓                        | ✓                        | ✗                        | ✗              | ✓                  | ✗                     | ✓                      | ✓                        |
| Own bootstrap nodes         | ✗                                       | ✓                               | ✗                        | ✓                        | ✗                        | ✗              | ✓                  | ✗                     | ✓                      | ✓                        |
| UDP, IPv6, LAN switches     | ✓                                       | start options                   | ✓                        | ✓                        | UDP, IPv6                | ✓              | ✓                  | ✓                     | ✓                      | ✓                        |
| Built-in bootstrap nodes    | ✓                                       | from nodes.tox.chat             | ✓                        | ✓                        | from nodes.tox.chat      | ✗              | ✓                  | ✓                     | ✓                      | ✓                        |
| **Profiles**                |                                         |                                 |                          |                          |                          |                |                    |                       |                        |                          |
| Own QR code                 | ✓                                       | to a file                       | ✓                        | ✓                        | ✓                        | ✗              | ✓                  | ✓                     | ✓                      | ✓                        |
| Scan QR codes               | ✗                                       | ✗                               | ✗                        | ✗                        | ✗                        | ✗              | ✗                  | ✗                     | ✗                      | ✗                        |
| Encrypted storage           | password                                | password, not logs              | keystore, not on web     | keystore, not on web     | ✗                        | ✗              | password           | ✗                     | keystore, Android only | ✗                        |
| Several profiles            | one at a time                           | one per run (one on Android)    | all online at once       | all online at once       | one per run              | ✗              | all online at once | all online at once    | all online at once     | all online at once       |
| Export, import              | .tox files                              | .tox file via -f                | encrypted backups        | ✓                        | .tox file via --savedata | ✗              | .tox files         | ✗                     | .tox files             | .tox files               |
| Delete a profile            | ✓                                       | ✗                               | ✓                        | ✓                        | ✗                        | ✗              | ✓                  | ✓                     | ✓                      | ✓                        |
| **Look**                    |                                         |                                 |                          |                          |                          |                |                    |                       |                        |                          |
| Theme                       | light or dark                           | dark, or the terminal's colours | dark only                | follows the system       | follows the terminal     | dark           | light or dark      | system, light or dark | follows the system     | follows the system       |
| Wallpaper colours           | ✗                                       | ✗                               | ✗                        | ✓                        | ✗                        | ✗              | ✗                  | ✗                     | ✓                      | ✗                        |
| Languages                   | 58, English on Android                  | English                         | 16                       | English                  | English                  | English        | English            | English               | English                | English                  |
| Text size                   | desktop only                            | by the terminal                 | ✗                        | ✓                        | by the terminal          | ✗              | ✓                  | ✗                     | ✓                      | ✗                        |
| **Sync and formats**        |                                         |                                 |                          |                          |                          |                |                    |                       |                        |                          |
| Linked devices (toxsync)    | ✗                                       | ✗                               | ✓                        | home or device           | home or device           | home or device | ✗                  | ✗                     | home or device         | home or device           |
| Tox.Share files             | ✗                                       | ✗                               | ✗                        | in groups                | ✗                        | ✗              | ✗                  | ✗                     | in groups              | ✗                        |
| Locations                   | ✗                                       | ✗                               | ✓                        | friends only             | ✗                        | ✗              | ✗                  | ✗                     | ✓                      | ✓                        |
| Relay-bot names             | ✗                                       | ✗                               | ✓                        | ✓                        | ✗                        | ✗              | ✗                  | ✗                     | ✓                      | ✗                        |
| Hide after a zero byte      | ✗                                       | ✓                               | ✓                        | ✓                        | ✗                        | ✗              | ✗                  | ✓                     | ✓                      | ✓                        |
| Pictures sent as QOI        | ✗                                       | ✗                               | ✓                        | ✓                        | ✗                        | ✗              | ✗                  | ✗                     | ✓                      | ✗                        |

[qtox]: qtox
[toxic]: toxic
[btox]: btox
[htox]: htox
[toxxi]: rs-toxcore-c/apps/toxxi
[rtox]: rs-toxcore-c/apps/rtox
[go tox]: go-toxcore-c/apps/client
[pytox]: py_toxcore_c/apps/client
[ktox]: jvm-toxcore-c/apps/client
[js tox]: https://github.com/TokTok/js-toxcore-c/tree/master/apps/client

## Android clients

Our Android apps should be roughly the same to use.

|                                | [hTox] | [bTox] | [kTox] | [Go Tox]          | [PyTox]           | [JS Tox] | [rTox]            | [qTox]            | [toxic]           |
| ------------------------------ | ------ | ------ | ------ | ----------------- | ----------------- | -------- | ----------------- | ----------------- | ----------------- |
| Stays connected                | ✓      | ✓      | ✓      | ✓                 | ✓                 | ✓        | ✓                 | ✓                 | ✓                 |
| Starts at boot                 | ✓      | ✓      | ✓      | ✓                 | ✓                 | ✗        | ✗                 | ✗                 | ✗                 |
| Rings over the lock screen     | ✓      | ✓      | ✓      | notification only | ✓                 | ✓        | ✗                 | notification only | ✗                 |
| Audio output                   | ✓      | ✓      | ✓      | speaker only      | earpiece, speaker | ✓        | earpiece, speaker | earpiece, speaker | earpiece, speaker |
| Share into the app             | ✗      | ✗      | ✗      | ✗                 | ✗                 | ✓        | ✗                 | ✓                 | ✗                 |
| Share the Tox ID to other apps | ✗      | ✗      | ✗      | ✗                 | ✗                 | ✓        | ✗                 | ✓                 | ✗                 |
| Picture from the camera        | ✓      | ✓      | ✓      | ✗                 | ✗                 | ✓        | ✗                 | ✗                 | ✗                 |
| Swipe to reply                 | ✓      | ✓      | ✓      | ✗                 | ✗                 | ✗        | ✗                 | ✗                 | ✗                 |

hTox also has a debug screen and runs on any of our Tox libraries (hs-toxcore,
c-toxcore or lean-toxcore).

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

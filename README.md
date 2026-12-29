# 🚀 RestClient

**Your HTTP requests, as plain text files.** Write them, run them, test them and commit them next to your code.

RestClient is a native desktop client for `.http` files, built with Free Pascal and Lazarus.

![Language](https://img.shields.io/badge/language-Object%20Pascal-blue)
![IDE](https://img.shields.io/badge/IDE-Lazarus-informational)
![License](https://img.shields.io/badge/license-LGPL%202.1-green)

![RestClient screenshot](docs/screenshots/screenshot-01.png)

## ✨ Features

- **Plain-text requests.** Keep many requests in one file, share them through Git and review them like any other code.
- **Run your way.** Run one request, run and jump to the next, or run them all. You can stop a run at any time.
- **Request chaining.** Use values from one response in the next request.
- **Built-in tests.** Add `# @assert` lines and see the results in the Test Results panel.
- **Environments.** Switch between `dev`, `staging`, `prod` and more from the toolbar.
- **Prompts.** Ask for one-time passwords and other values just before a request is sent.
- **A comfortable editor.** Syntax highlighting, code completion, templates, formatting, search and replace, and live diagnostics.
- **Easy export.** Copy a request as cURL (bash or Windows `cmd`), generate curl scripts, or export to Postman.
- **Made for daily use.** Tabs, recent files, session restore, and light and dark themes.

## ⚡ Quick start

Paste this into a new tab and press <kbd>F5</kbd>:

```http
@baseUrl = https://jsonplaceholder.typicode.com

### Get all posts
# @name getPosts
# @assert status == 200
GET {{baseUrl}}/posts
Accept: application/json

### Get comments of the first post
GET {{baseUrl}}/posts/{{getPosts.response.body.$[0].id}}/comments
Accept: application/json
```

Run the first request before the second one, because the second uses its response.

For more, open [`example.http`](example.http), [`httpbin.http`](httpbin.http) or [`prompts.http`](prompts.http).

## 🌍 Environments

Put your variables in environment files next to your `.http` file:

```
.env            # shared values
.env.dev        # overrides for dev
.env.staging    # overrides for staging
.env.prod       # overrides for prod
```

Then read them with `$dotenv`:

```http
GET {{$dotenv BASE_URL}}/users/{{$dotenv USERNAME}}
```

Values in `.env.<environment>` override those in `.env`. Choose the environment in the toolbar, and edit the files in **Tools → Environment Variables**.

On **auto**, the first of these variables with a usable value picks the environment:

`APP_ENV`, `NODE_ENV`, `RAILS_ENV`, `RACK_ENV`, `SPRING_PROFILES_ACTIVE`, `ASPNETCORE_ENVIRONMENT`, `DOTNET_ENVIRONMENT`, `MIX_ENV`, `DJANGO_SETTINGS_MODULE`, `MODE`

> 🔒 **Keep secrets out of Git.** Add the environment files that hold real credentials to your `.gitignore`.

## ✅ Assertions

```http
### Get a user
# @assert status == 200
# @assert $isset(body.$.id)
# @assert headers.Content-Type contains 'json'
GET https://jsonplaceholder.typicode.com/users/1
```

## ⌨️ Shortcuts

| Action | Keys |
| --- | --- |
| Run request | <kbd>F5</kbd> |
| Run and go to next | <kbd>F6</kbd> |
| Run all | <kbd>Ctrl</kbd> + <kbd>F5</kbd> |
| Stop | <kbd>Shift</kbd> + <kbd>F5</kbd> |
| Complete code | <kbd>Ctrl</kbd> + <kbd>Space</kbd> |
| Expand template | <kbd>Ctrl</kbd> + <kbd>J</kbd> |
| Format document | <kbd>Ctrl</kbd> + <kbd>Shift</kbd> + <kbd>F</kbd> |
| Show or hide the log | <kbd>Ctrl</kbd> + <kbd>L</kbd> |
| Switch theme | <kbd>Ctrl</kbd> + <kbd>Shift</kbd> + <kbd>T</kbd> |

## 🛠️ Build from source

You need:

- [Lazarus](https://www.lazarus-ide.org/) with Free Pascal
- The `SynEdit` and `laz.virtualtreeview_package` packages, which come with Lazarus
- **libcurl**
  - Windows: put `libcurl.dll` (and any DLLs it depends on) next to the executable.
  - Debian or Ubuntu: `sudo apt install libcurl4-openssl-dev`

Then open `RestClient.lpi` in Lazarus and press <kbd>F9</kbd>, or build from the command line:

```bash
lazbuild RestClient.lpi
```

## 📁 Project layout

| Folder | Contents |
| --- | --- |
| `completion/` | Code completion and templates |
| `env/` | Environment files and variable resolution |
| `execution/` | Running requests and reporting tests |
| `libs/` | The `.http` parser and third-party libraries |
| `ui/` | Editor tools, viewers and dialogs |

## 🤝 Contributing

Issues and pull requests are welcome. Please keep changes small and focused, and leave the code in `libs/` as it is.

## 📄 License

RestClient is released under the [GNU Lesser General Public License v2.1](https://www.gnu.org/licenses/old-licenses/lgpl-2.1.html). Third-party code keeps its own license.

# Zigend

![Header](assets/github-header-banner.png)

We have frontend, we have backend. Then we have Zigend(just another generic fullstack framework written for fun).

## Overview

![Demo Video](docs/Demo/output.gif)

This is a simple web development framework written in zig. It is not much, for now everything inside templates and static will be served and auto routed.

## Quickstart

> I only tested this program and I think for now it only works for linux

### Linux

1. Download the binary inside release page
2. Make yourself a nice file directory containing templates and static under src. Where the binary should be placed on root directory

Example from root/:

- Zigend(binary)
- src/
  - templates/
    - index.html
  - static/
    - style.css

Please do note that it will auto route anything inside `templates/`. Meaning, if you put another `about.html` inside `templates/` it will automatically make the endpoint available from the stem name `/about`. For any file inside `static/` it will also autoserve it, but with the file extension inluded. E.g style.css will be served as /style.css

1. run `chmod +x to_that_binary`

```txt
    Zigend: Simple Zig Framework for Web Development
    -d, --debug: Enable Debugging (default to false)
    -p, --port: Set port to listen to (default to 8080)
    -h, --host: Set host to listen to (default to 0.0.0.0)
    --set-templates: Set target directory of templates
    --set-static: Set target directory of static
```

## Checklist

- [X] Simple working server, return .html file when method is GET
- [ ] Simple form POST support. Im not sure yet how to do this but we ball.
- [X] Router, this Zigend framework should have its own file structure.
- [ ] Backend-to-Frontend, ensure seamless data transfer from backend to frontend(maybe using a tokenizer and parser for anything inside "")
- [X] style.css cant be detected
- [ ] favicon.ico also cant be reached
- [-] if no js then pure zig with {{}} which is simpler
- [-] handle config for abolute path of both templates and static - partially done (user needs to use args)

## AI Usage

LATEST SHIP (2nd Ship):
Since this is the first time I am dealing with file parsing alongside auto routing I had to ask AI to teach me. But no ai code in this whatsoever. Just the syntax.

BELOW IS AS PER FIRST SHIP:
All the code is entirely handwritten, I only asked AI for debugging session when abnormal error occurs and not the syntax or writing style itself.

I also mostly refer to my previous project's code

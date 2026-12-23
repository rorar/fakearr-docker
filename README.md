# fakearr-docker

An unofficial container image of [FakeArr](https://github.com/elfhosted/fakearr) by [ElfHosted](https://github.com/elfhosted).

FakeArr is a Newznab indexer for EasyNews that works with DebriDav, Prowlarr, Radarr and Sonarr.
This repository holds only the packaging: a `Dockerfile` and a GitHub Actions workflow.
The build downloads the FakeArr source from upstream and does not change the application code.
Report problems with FakeArr itself [upstream](https://github.com/elfhosted/fakearr/issues), and problems with the image here.

## Image

`ghcr.io/rorar/fakearr`, for `linux/amd64`.

| Tag | Content |
|---|---|
| `rolling`, `latest` | The newest upstream `main` commit that passed the smoke test |
| `sha-<commit>` | Built from that commit of **this** repository |
| `v*` | Built from that git tag of this repository |

The workflow is scheduled daily. It pushes an image only after the container answers on `/api`, both as root and as `99:100`.
GitHub disables the schedule after 60 days without activity in this repository. After that, the tags stay on the last build until the workflow is enabled again under **Actions**.

The `rolling`, `latest` and `sha-` tags can move, because a daily run builds the same packaging commit with newer upstream code.
To pin an exact image, use its digest (`ghcr.io/rorar/fakearr@sha256:...`).
To see which upstream commit an image contains, run:

```bash
docker pull ghcr.io/rorar/fakearr:rolling
docker inspect -f '{{index .Config.Labels "io.github.rorar.fakearr.upstream-revision"}}' ghcr.io/rorar/fakearr:rolling
```

## Usage

```bash
docker run -d --name fakearr \
  -p 5001:5001 \
  -e EASYNEWS_VERSION=plusplus \
  -e EASYNEWS_ADDON_URL=https://en.pantelx.com \
  -e EASYNEWS_USERNAME=my_user \
  -e EASYNEWS_PASSWORD=my_pass \
  -e FAKEARR_BASE_URL=http://192.168.1.10:5001 \
  ghcr.io/rorar/fakearr:rolling
```

| Variable | Meaning |
|---|---|
| `EASYNEWS_VERSION` | `plus` for [EasyNews+](https://github.com/Sleeyax/stremio-easynews-addon), `plusplus` for [EasyNews++](https://github.com/panteLx/easynews-plus-plus) |
| `EASYNEWS_ADDON_URL` | Base URL of that addon, **without** a trailing slash. With the slash that the upstream `sample.env` shows, the addon answers 404 and every search is empty. The addon receives your EasyNews login, so use an instance that you trust |
| `EASYNEWS_USERNAME`, `EASYNEWS_PASSWORD` | Your EasyNews login |
| `FAKEARR_BASE_URL` | URL of FakeArr that Prowlarr, Radarr, Sonarr and DebriDav can reach. It goes into the NZB links |

The [upstream README](https://github.com/elfhosted/fakearr#environment-variables) and
[`sample.env`](https://github.com/elfhosted/fakearr/blob/main/sample.env) list the optional variables for sorting, languages and quality.

There is no web UI, and `/` returns 404. The Newznab endpoint is `/api`:

```bash
curl 'http://127.0.0.1:5001/api?t=caps'
```

To run without root, for example on Unraid, add `--user 99:100`.

## Security

Keep port `5001` inside a trusted network:

- FakeArr has no authentication.
- FakeArr runs on the Flask development server.
- The Werkzeug debugger is off by default, whereas upstream always turns it on. To turn it on for troubleshooting, add `-e FLASK_DEBUG=1`. The debugger can run code in the container and is protected only by a PIN, which is in the container log.
- With either setting, the container log contains your EasyNews username and password, because FakeArr logs every addon URL. They are URL-encoded there (`@` appears as `%40`), so a text search for your password can miss them. Before you share a log, remove every line that contains `%22password%22`.

## Build locally

```bash
docker build -t fakearr:local .
```

The default `UPSTREAM_REF` in the `Dockerfile` is a fixed upstream commit. To build another commit, add `--build-arg UPSTREAM_REF=<commit>`.

## License and credit

FakeArr is the work of ElfHosted and its contributors. It is licensed under
[CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/), which does not permit commercial use.
See the [upstream license file](https://github.com/elfhosted/fakearr/blob/main/LICENCE.md). The image contains a copy at `/app/LICENCE.md`.

Changes in the image: the application code is unmodified. The image leaves out `.git` and `sample.env` and adds a health check. It starts FakeArr with `flask run` instead of `python fakearr.py`, so that the debugger is off by default.

ElfHosted does not endorse this repository and is not affiliated with it.

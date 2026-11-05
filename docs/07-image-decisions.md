# Image decisions

## Base image

Node.js 24 on Debian Slim (`node:24-slim`) was chosen as the base image to provide a balance between small image size, minimal attack surface, and full runtime compatibility without the musl/glibc issues of Alpine.

## Before and after

- **Before optimization:** Building the initial image without exclusions included local metadata, `.git`, and extra workspace files, resulting in an image size of 353 MB.
- **After optimization:** Adding `.dockerignore` excluded local development files, Git history, and build artifacts, reducing the image size to 299 MB (a saving of 54 MB). Furthermore, structuring layer caching (`npm ci` before copying source code) and running as `USER node` significantly improved build times and container runtime security.

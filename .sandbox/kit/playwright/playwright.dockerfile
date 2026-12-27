FROM node:26-trixie-slim AS build
ARG PLAYWRIGHT_VERSION
ENV PLAYWRIGHT_BROWSERS_PATH=/out/opt/playwright
RUN touch /before && npx -y "playwright@${PLAYWRIGHT_VERSION}" install --with-deps --only-shell chromium
# Ship the libraries and fonts that --with-deps just installed: the sandbox doesn't have them.
RUN find /usr/lib /usr/share/fonts /usr/share/fontconfig /etc/fonts ! -type d -cnewer /before | xargs -d '\n' cp -a --parents -t /out

FROM scratch
COPY --from=build /out/ /
ENV PLAYWRIGHT_BROWSERS_PATH=/opt/playwright

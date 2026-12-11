ARG PG_MAJOR
FROM postgres:${PG_MAJOR}-trixie AS pg
# postgres links against libraries the sandbox doesn't have. Ship them with it.
RUN mkdir -p /out && dpkg -L libnuma1 libicu76 liburing2 libpq5 libllvm19 libxslt1.1 libz3-4 | grep '\.so' | xargs cp -a --parents -t /out

FROM scratch
ARG PG_MAJOR
COPY --from=pg /out/ /
COPY --from=pg /usr/lib/postgresql/${PG_MAJOR} /usr/lib/postgresql/${PG_MAJOR}
COPY --from=pg /usr/share/postgresql /usr/share/postgresql
ENV PATH=$PATH:/usr/lib/postgresql/${PG_MAJOR}/bin

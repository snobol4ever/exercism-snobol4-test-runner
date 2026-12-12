# Prefer a pinned hash that matches what is used in other test runners.
#
# alpine:3.24.2@sha256:294b683cb724975bec92580e1e685676bd4b50bda910ddb8c51d4cabeaec77e6

# Build CSNOBOL4 from source: Phil Budne's current source with https://github.com/philbudne/csnobol4/pull/6, whose
# json.sno the runner needs. Once that is merged, change the repository and the commit to his; once a release has it,
# build that release and drop the bootstrap.
FROM alpine:3.25.0@sha256:69447917796609cfd4bc55d0e4989e311549510ca3c5ee4eb768e25dce5f78bc AS build

ARG CSNOBOL4_REPO=https://github.com/snobol4ever/csnobol4.git
# The head of branch json-fixes.
ARG CSNOBOL4_COMMIT=ef48a743b788e4431f727b638fc597f8ed8ee6ad

# A checkout, unlike a release, needs a snobol4 to generate its C source. This release builds one, for this stage only.
ARG BOOTSTRAP_VERSION=2.3.3
ARG BOOTSTRAP_SHA256=bfd53071d69283776f5b2764f7865d354b89d372569854a18878e59f57388ed2

RUN apk add --no-cache build-base m4 curl git

WORKDIR /build/bootstrap
RUN curl -sSfL -o snobol4.tar.gz "https://ftp.regressive.org/snobol4/snobol4-${BOOTSTRAP_VERSION}.tar.gz" && \
    echo "${BOOTSTRAP_SHA256}  snobol4.tar.gz" | sha256sum -c - && \
    tar xzf snobol4.tar.gz --strip-components=1 && \
    ./configure && \
    make xsnobol4 && \
    mkdir bin && \
    cp xsnobol4 bin/snobol4

WORKDIR /build/csnobol4
RUN git init -q && \
    git fetch -q --depth 1 "${CSNOBOL4_REPO}" "${CSNOBOL4_COMMIT}" && \
    git checkout -q FETCH_HEAD && \
    export PATH="/build/bootstrap/bin:${PATH}" && \
    ./configure --prefix=/usr/local && \
    make && \
    make install

# Only the interpreter and its library (bq.sno for every test.sno, json.sno for the runner) go into the final image.
FROM alpine:3.25.0@sha256:69447917796609cfd4bc55d0e4989e311549510ca3c5ee4eb768e25dce5f78bc

COPY --from=build /usr/local/bin/snobol4 /usr/local/bin/snobol4
COPY --from=build /usr/local/lib/snobol4 /usr/local/lib/snobol4

WORKDIR /opt/test-runner
COPY bin/run.sh bin/run.sno bin/
ENTRYPOINT ["/opt/test-runner/bin/run.sh"]

IMAGE ?= dangerous-balloons-gnat
DOCKER ?= docker
HOST_UID := $(shell id -u)
HOST_GID := $(shell id -g)

.PHONY: build image clean

build: image
	mkdir -p obj bin
	$(DOCKER) run --rm \
		--user $(HOST_UID):$(HOST_GID) \
		-e HOME=/tmp \
		-v "$(CURDIR)":/src \
		-w /src \
		$(IMAGE) \
		gprbuild -P dangerous_balloons.gpr

image:
	$(DOCKER) build -t $(IMAGE) .

clean:
	rm -rf obj bin

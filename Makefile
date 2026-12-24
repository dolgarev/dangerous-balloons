IMAGE ?= dangerous-balloons-gnat
DOCKER ?= docker
HOST_UID := $(shell id -u)
HOST_GID := $(shell id -g)

.PHONY: build image test clean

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

test: image
	mkdir -p obj bin
	$(DOCKER) run --rm \
		--user $(HOST_UID):$(HOST_GID) \
		-e HOME=/tmp \
		-v "$(CURDIR)":/src \
		-w /src \
		$(IMAGE) \
		bash -c 'gprbuild -P tests/tests.gpr && ./bin/test_level_transition && ./bin/test_balloon_spawn && ./bin/test_maze_random && ./bin/test_maze_rules && ./bin/test_game_rules && ./bin/test_game_flow && ./bin/test_input_logic'

clean:
	rm -rf obj bin

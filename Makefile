# Linux build (GNU make). Needs Lazarus (lazbuild) and libcurl.
# Override on the command line, e.g.: make LAZBUILD=/opt/lazarus/lazbuild

LAZBUILD ?= lazbuild
LAZFLAGS ?=
PROJECT  := RestClient.lpi
TARGET   := RestClient

.PHONY: all build rebuild run clean help

all: build

build:
	$(LAZBUILD) $(LAZFLAGS) $(PROJECT)

rebuild: clean
	$(LAZBUILD) -B $(LAZFLAGS) $(PROJECT)

run: build
	./$(TARGET)

clean:
	rm -rf lib
	rm -f $(TARGET)

help:
	@echo "Targets: build (default), rebuild, run, clean, help"

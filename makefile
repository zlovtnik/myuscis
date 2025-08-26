.PHONY: build clean install test examples deps

# Build the project
build:
	dune build

# Clean build artifacts
clean:
	dune clean

# Install dependencies
deps:
	opam install --deps-only .

# Install the library
install: build
	dune install

# Run tests
test:
	dune runtest

# Run main example
main: build
	dune exec main/main.exe

# Run examples (alias for main)
examples: main

# Setup development environment
setup: deps build

# Format code
format:
	dune build @fmt --auto-promote

# Check code
check:
	dune build @check

# Build documentation
doc:
	dune build @doc

# Watch mode for development
watch:
	dune build --watch

# Create release build
release:
	dune build --profile release

# Run specific example
example-%:
	dune exec main/$*.exe

help:
	@echo "Available targets:"
	@echo "  build     - Build the project"
	@echo "  clean     - Clean build artifacts"
	@echo "  deps      - Install dependencies"
	@echo "  install   - Install the library"
	@echo "  test      - Run tests"
	@echo "  main      - Run the main example"
	@echo "  examples  - Run examples (alias for main)"
	@echo "  setup     - Setup development environment"
	@echo "  format    - Format code"
	@echo "  check     - Check code"
	@echo "  doc       - Build documentation"
	@echo "  watch     - Build in watch mode"
	@echo "  release   - Create release build"
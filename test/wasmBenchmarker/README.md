# WASM benchmarks

## Requirements

Compile test cases with a forced `-O2` optimization level:

```sh
emcmake cmake -DCMAKE_C_FLAGS=-O2 -GNinja -Bout/wasm && ninja -C out/wasm
```

You can also experiment with different levels in different output directories.

```sh
emcmake cmake -DCMAKE_C_FLAGS=-Oz -GNinja -Bout/wasm-tiny && ninja -C out/wasm-tiny
```

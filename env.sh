#!/bin/sh
export CMAKE_GENERATOR=Ninja
if command -v ccache
then
    export CMAKE_C_COMPILER_LAUNCHER=ccache
    export CMAKE_CXX_COMPILER_LAUNCHER=ccache
fi

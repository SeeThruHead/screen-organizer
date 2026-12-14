#!/bin/bash
set -e

cd "$(dirname "$0")"

mkdir -p build

swiftc -o build/NamingTests \
    ScreenOrganizer/CaptureDescription.swift \
    ScreenOrganizer/DescribedName.swift \
    ScreenOrganizer/RecognizedLine.swift \
    Tests/main.swift

build/NamingTests

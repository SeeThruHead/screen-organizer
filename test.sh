#!/bin/bash
set -e

cd "$(dirname "$0")"

mkdir -p build

swiftc -o build/NamingTests \
    ScreenOrganizer/CaptureDescription.swift \
    ScreenOrganizer/DescribedName.swift \
    ScreenOrganizer/RecognizedLine.swift \
    Tests/main.swift

swiftc -o build/PasteboardTests \
    ScreenOrganizer/CapturePasteboard.swift \
    ScreenOrganizer/SupportedFormats.swift \
    Tests/Pasteboard/main.swift \
    -framework Cocoa

build/NamingTests
build/PasteboardTests

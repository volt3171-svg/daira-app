#!/bin/sh
. ~/env.sh; cd /downloads/youth-app/app
flutter build apk --release --target-platform android-arm64 > ~/build.log 2>&1; echo "exit $?" >> ~/build.log

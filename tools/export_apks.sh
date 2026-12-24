#!/usr/bin/env sh
# Exports one APK per target; the engine is ~25 MB per CPU type and a phone needs only one of them.
# Usage: tools/export_apks.sh OUT_PREFIX TARGET...   TARGET = arm64 | armv7 | all | x86_64 (emulator only, never for players)
# Writes OUT_PREFIX-arm64.apk and so on; "all" is OUT_PREFIX.apk (every phone, bigger).
# Version codes: all = code, armv7 = code+1, arm64 = code+2, so a store can offer the best match and updates still grow
# (prepare_release.sh leaves a gap of 10 between runs). Changes export_presets.cfg only while it runs.
set -eu
prefix="$1"; shift
cfg=export_presets.cfg
cp "$cfg" "$cfg.orig"
trap 'mv "$cfg.orig" "$cfg"' EXIT
code="$(sed -n 's/^version\/code=//p' "$cfg.orig")"
mkdir -p "$(dirname "$prefix")"

# Gradle hides why a repository refused; print each one's real answer for the plugin that usually fails
repo_status() {
	pom=org/jetbrains/kotlin/android/org.jetbrains.kotlin.android.gradle.plugin/2.1.21/org.jetbrains.kotlin.android.gradle.plugin-2.1.21.pom
	for repo in https://dl.google.com/dl/android/maven2 https://repo.maven.apache.org/maven2 https://plugins.gradle.org/m2 \
		https://central.sonatype.com/repository/maven-snapshots https://maven-central.storage-download.googleapis.com/maven2; do
		echo "repo $repo: $(wget -S --spider -T 20 -t 1 "$repo/$pom" 2>&1 | grep -E 'HTTP/|failed|unable|timed out' | tr -s ' \n' ' ' || true)"
	done
}

if [ -n "${CI:-}" ]; then
	mkdir -p /root/.gradle/init.d
	cp tools/gradle/central_mirror.init.gradle /root/.gradle/init.d/
fi

for target in "$@"; do
	case "$target" in
		all) v7=true; v8=true; add=0; out="$prefix.apk" ;;
		armv7) v7=true; v8=false; add=1; out="$prefix-armv7.apk" ;;
		arm64) v7=false; v8=true; add=2; out="$prefix-arm64.apk" ;;
		x86_64) v7=false; v8=false; add=3; out="$prefix-x86_64.apk" ;;
		*) echo "export_apks: unknown target $target" >&2; exit 2 ;;
	esac
	x64=false; [ "$target" = x86_64 ] && x64=true
	sed -e "s/^architectures\/x86_64=.*/architectures\/x86_64=$x64/" \
		-e "s/^architectures\/armeabi-v7a=.*/architectures\/armeabi-v7a=$v7/" \
		-e "s/^architectures\/arm64-v8a=.*/architectures\/arm64-v8a=$v8/" \
		-e "s/^version\/code=.*/version\/code=$((code + add))/" "$cfg.orig" > "$cfg"
	# two retries for a passing network error while Gradle downloads its dependencies
	for attempt in 1 2 3; do
		godot --headless --install-android-build-template --export-release "Android" "$out" && break
		echo "export of $target failed (attempt $attempt)"
		# Gradle remembers a "not found" answer, on disk and in its daemon, so a plain retry repeats it in seconds
		if [ -n "${CI:-}" ]; then
			repo_status
			pkill -f GradleDaemon || true
			rm -rf /root/.gradle/caches/modules-2
		fi
		sleep $((attempt * 30))
	done
	test -s "$out"
	libs="$(unzip -l "$out" | grep -o 'lib/[^/]*/libgodot_android.so' | sort | tr '\n' ' ')"
	case "$target" in
		all) want="lib/arm64-v8a/libgodot_android.so lib/armeabi-v7a/libgodot_android.so " ;;
		armv7) want="lib/armeabi-v7a/libgodot_android.so " ;;
		arm64) want="lib/arm64-v8a/libgodot_android.so " ;;
		x86_64) want="lib/x86_64/libgodot_android.so " ;;
	esac
	[ "$libs" = "$want" ] || { echo "::error::$out has the wrong engine files: $libs"; exit 1; }
	echo "export_apks: $out $(wc -c < "$out") bytes, code $((code + add))"
done

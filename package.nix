{
	pkgs,
	stdenv,
	lib,
	applyPatches,
	fetchgit,
	fetchzip,
	fetchurl,
	fetchpatch,
	fetchFromGitHub,
	git,
	meson,
	ninja,
	gcc,
	cmake,
	pkg-config,
	python3,
	makeWrapper,

	sdl3,
	libglvnd,
	libgbm,
	libffi,
	cairo,
	vulkan-loader,

	libxau,
	libxdmcp,
	libxcb,
	libx11,
	libxrandr,
	libxkbcommon,

	wayland-scanner,
	wayland-protocols,
	egl-wayland,
	wayland,
	libdecor,

	meson2nix,
	gitRev ? "unknown",
	overrideOptions ? {},
}:

let
	defaultOptions = (meson2nix.readOptions ./meson_options.txt);

	lak = meson2nix.fetchWrap ./. "lak";

	lakSubprjs = (import "${lak.src}/nix/subprojects.nix" {
		inherit stdenv pkgs meson2nix;
		overrideOptions = defaultOptions // overrideOptions;
	});

	mesonFlags = (import "${lak.src}/nix/options.nix" {
		inherit meson2nix;
		overrideOptions = overrideOptions;
	}).mesonFlags;

	subprojects = [
		lak
		(meson2nix.fetchWrap ./. "libraw")
	];
in
stdenv.mkDerivation (finalAttrs: {
	pname = "rye";
	version = "v0.2.2";
	meta.maintainers = [{
		name = "LAK132";
		github = "LAK132";
		githubId = 1386467;
	}];

	src = ./.;

	# runs out of ram in release builds
	mesonBuildType = "debug";

	nativeBuildInputs = [
		git
		meson
		ninja
		gcc
		cmake
		pkg-config
		python3
		makeWrapper
		sdl3
	] ++ lib.optionals stdenv.hostPlatform.isLinux [
		libglvnd
		libgbm
		libffi
		cairo

		libxau
		libxdmcp
		libxcb
		libx11
		libxrandr
		libxkbcommon

		wayland-scanner
		wayland-protocols
		egl-wayland
		wayland
		libdecor
	];

	buildInputs = [
		sdl3
	] ++ lib.optionals stdenv.hostPlatform.isLinux [
		libxkbcommon
		wayland
	] ++ lib.optionals lakSubprjs.needsVulkan [
		vulkan-loader
	];

	mesonFlags = mesonFlags;

	postPatch = (lib.concatMapStrings meson2nix.symlinkSubproject subprojects) + ''
		${lakSubprjs.postPatch}

		echo "echo \"#ifndef GIT_HASH\" > \$1" > generate_git_file.sh
		echo "echo \"#define GIT_HASH \\\"${gitRev}\\\"\" >> \$1" >> generate_git_file.sh
		echo "echo \"#endif\" >> \$1" >> generate_git_file.sh
		echo "echo \"#ifndef GIT_TAG\" >> \$1" >> generate_git_file.sh
		echo "echo \"#define GIT_TAG \\\"${finalAttrs.version}\\\"\" >> \$1" >> generate_git_file.sh
		echo "echo \"#endif\" >> \$1" >> generate_git_file.sh
	'';

	postFixup = lib.optionalString lakSubprjs.needsVulkan ''
		wrapProgram "$out/bin/rye" \
			--set LD_LIBRARY_PATH "${lib.makeLibraryPath [ vulkan-loader ]}"
	'';
})

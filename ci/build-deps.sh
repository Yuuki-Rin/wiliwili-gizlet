#!/usr/bin/env bash
# Build FFmpeg 7.1.1 (minimal), libplacebo 7.360.1 and libmpv 0.41.0 into $DEPS.
# Called by ci/build.sh. Everything is pinned and checksum-verified.
set -euo pipefail

: "${WORK:?WORK is not set}"
: "${DEPS:?DEPS is not set}"
JOBS="${JOBS:-$(nproc)}"
DL="$WORK/downloads"
SRC="$WORK/src"
BUILD="$WORK/build"
mkdir -p "$DL" "$SRC" "$BUILD" "$DEPS"

fetch() {
  local url="$1" file="$2" sha="$3"
  if [ ! -f "$DL/$file" ]; then
    echo "downloading $file"
    curl -fsSL --retry 3 --retry-delay 2 -o "$DL/$file.part" "$url"
    mv "$DL/$file.part" "$DL/$file"
  fi
  echo "$sha  $DL/$file" | sha256sum -c -
}

FFMPEG_VERSION="7.1.1"
MPV_VERSION="0.41.0"
LIBPLACEBO_VERSION="7.360.1"

fetch "https://ffmpeg.org/releases/ffmpeg-${FFMPEG_VERSION}.tar.xz" \
  "ffmpeg-${FFMPEG_VERSION}.tar.xz" \
  "733984395e0dbbe5c046abda2dc49a5544e7e0e1e2366bba849222ae9e3a03b1"
fetch "https://github.com/mpv-player/mpv/archive/refs/tags/v${MPV_VERSION}.tar.gz" \
  "mpv-${MPV_VERSION}.tar.gz" \
  "ee21092a5ee427353392360929dc64645c54479aefdb5babc5cfbb5fad626209"
fetch "https://github.com/haasn/libplacebo/archive/refs/tags/v${LIBPLACEBO_VERSION}.tar.gz" \
  "libplacebo-v${LIBPLACEBO_VERSION}.tar.gz" \
  "d05fdf90bea2f629eaa2d115e909fd356388ac639e54f77b87a018a6d76224bd"

if [ ! -d "$SRC/ffmpeg" ]; then
  tar -xJf "$DL/ffmpeg-${FFMPEG_VERSION}.tar.xz" -C "$SRC"
  mv "$SRC/ffmpeg-${FFMPEG_VERSION}" "$SRC/ffmpeg"
fi
if [ ! -d "$SRC/mpv" ]; then
  tar -xzf "$DL/mpv-${MPV_VERSION}.tar.gz" -C "$SRC"
  mv "$SRC/mpv-${MPV_VERSION}" "$SRC/mpv"
fi
if [ ! -d "$SRC/libplacebo" ]; then
  tar -xzf "$DL/libplacebo-v${LIBPLACEBO_VERSION}.tar.gz" -C "$SRC"
  mv "$SRC/libplacebo-${LIBPLACEBO_VERSION}" "$SRC/libplacebo"
fi

export PKG_CONFIG_PATH="$DEPS/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
export LD_LIBRARY_PATH="$DEPS/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

# ---------------------------------------------------------------- FFmpeg ----
if [ ! -f "$DEPS/lib/pkgconfig/libavcodec.pc" ]; then
  echo "=== FFmpeg ${FFMPEG_VERSION} ==="
  mkdir -p "$BUILD/ffmpeg"
  (
    cd "$BUILD/ffmpeg"
    "$SRC/ffmpeg/configure" \
      --prefix="$DEPS" --arch=aarch64 --target-os=linux \
      --enable-shared --disable-static --disable-programs --disable-doc --disable-debug \
      --disable-autodetect --enable-openssl --enable-zlib \
      --disable-everything --enable-avfilter --enable-swscale --enable-swresample \
      --enable-decoder=h264,hevc,av1,vp8,vp9,mpeg4,mpeg2video,mjpeg,png,aac,aac_latm,mp3,mp3float,flac,opus,vorbis,ac3,eac3,alac,ass,subrip,webvtt,pcm_s16le,pcm_s16be,pcm_u8,pcm_s24le,pcm_s32le,pcm_f32le,pcm_alaw,pcm_mulaw \
      --enable-demuxer=mov,matroska,flv,live_flv,mpegts,hls,mpeg,avi,wav,mp3,ogg,flac,aac,webm_dash_manifest,image2,concat \
      --enable-parser=h264,hevc,av1,vp8,vp9,mpeg4video,mpegvideo,aac,aac_latm,mpegaudio,flac,opus,vorbis,ac3,eac3 \
      --enable-bsf=h264_mp4toannexb,hevc_mp4toannexb,aac_adtstoasc,vp9_superframe,vp9_superframe_split,av1_frame_merge,av1_frame_split,extract_extradata,dump_extra,filter_units \
      --enable-protocol=file,pipe,http,https,tcp,tls,hls,data,crypto,httpproxy,udp,rtp,rtmp,rtmps,rtmpt,rtmpts,rtmpe,rtmpte \
      --enable-encoder=png,mjpeg --enable-muxer=image2,image2pipe \
      --enable-filter=aresample,aformat,format,scale,crop,pad,fps,setpts,trim,atrim,volume,pan,anull,null,anullsrc,buffersink,buffersrc,copy,transpose,rotate,hflip,vflip,overlay,lavfi
    make -j"$JOBS"
    make install
  )
else
  echo "FFmpeg already installed in $DEPS"
fi

# ------------------------------------------------------------- libplacebo ---
echo "=== libplacebo ${LIBPLACEBO_VERSION} ==="
rm -rf "$BUILD/libplacebo"
meson setup "$BUILD/libplacebo" "$SRC/libplacebo" \
  --prefix="$DEPS" --libdir=lib --buildtype=release --wrap-mode=nodownload \
  -Dvulkan=disabled -Dshaderc=disabled -Dglslang=disabled -Dd3d11=disabled \
  -Ddemos=false -Dtests=false -Dlcms=disabled -Ddovi=disabled -Dlibdovi=disabled
meson compile -C "$BUILD/libplacebo" -j "$JOBS"
meson install -C "$BUILD/libplacebo"

# ------------------------------------------------------------------- mpv ----
echo "=== mpv ${MPV_VERSION} (libmpv) ==="
rm -rf "$BUILD/mpv"
meson setup "$BUILD/mpv" "$SRC/mpv" \
  --prefix="$DEPS" --libdir=lib --buildtype=release --default-library=shared --wrap-mode=nodownload \
  -Dlibmpv=true -Dcplayer=false -Dmanpage-build=disabled -Dlua=disabled -Dtests=false \
  -Dgpl=true -Degl=enabled -Dgl=enabled -Dplain-gl=enabled -Dx11=disabled -Dwayland=disabled -Dvulkan=disabled \
  -Ddrm=disabled -Dgbm=disabled -Dalsa=enabled -Dpulse=disabled -Djack=disabled -Dpipewire=disabled \
  -Doss-audio=disabled -Dopenal=disabled -Dsdl2-audio=disabled -Dsdl2-video=disabled -Diconv=enabled \
  -Dlibarchive=disabled -Duchardet=disabled -Dvapoursynth=disabled -Djavascript=disabled -Dlcms2=disabled \
  -Dlibbluray=disabled -Ddvdnav=disabled -Dcdda=disabled -Drubberband=disabled -Dzimg=disabled \
  -Dshaderc=disabled -Dspirv-cross=disabled -Dlibavdevice=disabled -Ddvbin=disabled \
  -Dvdpau=disabled -Dvaapi=disabled -Dcuda-hwaccel=disabled -Dcuda-interop=disabled -Dcplugins=disabled \
  -Dzlib=enabled -Dbuild-date=false -Dsndio=disabled -Dx11-clipboard=disabled
meson compile -C "$BUILD/mpv" -j "$JOBS"
meson install -C "$BUILD/mpv"

echo "=== dependencies ready in $DEPS ==="
ls -1 "$DEPS/lib" | grep -E '^(libmpv|libplacebo|libavcodec|libavformat|libavutil|libswscale)' || true


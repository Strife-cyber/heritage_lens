cmake_minimum_required(VERSION 3.22.1)

project("target_ar_mobile")

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# --- Third-party SDKs (override with -D<VAR>=<path>) -------------------------
# Gradle passes both (from the vuforiaSdkDir / filamentRoot gradle properties or the VUFORIA_SDK_DIR / FILAMENT_ROOT
# environment variables). Neither SDK is part of this package: every app developer downloads them.
set(VUFORIA_ENGINE "$ENV{VUFORIA_SDK_DIR}" CACHE PATH "Vuforia Engine SDK root")
if(NOT EXISTS "${VUFORIA_ENGINE}/build/include")
    message(FATAL_ERROR "Vuforia Engine SDK not found at ${VUFORIA_ENGINE}. Download vuforia-sdk-android-11-4-4 "
                        "from the Vuforia developer portal and extract it there, or pass -DVUFORIA_ENGINE=<path>.")
endif()

set(FILAMENT_ROOT "$ENV{FILAMENT_ROOT}" CACHE PATH "Filament native SDK root")
if(NOT EXISTS "${FILAMENT_ROOT}/include")
    message(FATAL_ERROR "Filament not found at ${FILAMENT_ROOT}. Download filament-v1.77.1-android-native.tgz "
                        "from https://github.com/google/filament/releases/tag/v1.77.1 and extract it there, "
                        "or pass -DFILAMENT_ROOT=<path>.")
endif()

find_library(ANDROID_LIBRARY android)
find_library(GLES3_LIBRARY GLESv3)
find_library(EGL_LIBRARY EGL)
find_library(LOG_LIBRARY log)

add_library(VUFORIA_LIBRARY SHARED IMPORTED)
set_property(TARGET VUFORIA_LIBRARY PROPERTY IMPORTED_LOCATION
             ${VUFORIA_ENGINE}/build/lib/${ANDROID_ABI}/libVuforiaEngine.so)

# Filament's static libraries reference each other cyclically, hence the link group below.
set(FILAMENT_LIB_DIR ${FILAMENT_ROOT}/lib/${ANDROID_ABI})
set(FILAMENT_LIBS
    ${FILAMENT_LIB_DIR}/libfilament.a
    ${FILAMENT_LIB_DIR}/libbackend.a
    ${FILAMENT_LIB_DIR}/libfilabridge.a
    ${FILAMENT_LIB_DIR}/libfilaflat.a
    ${FILAMENT_LIB_DIR}/libutils.a
    ${FILAMENT_LIB_DIR}/libgeometry.a
    ${FILAMENT_LIB_DIR}/libbluevk.a
    ${FILAMENT_LIB_DIR}/libzstd.a
    ${FILAMENT_LIB_DIR}/libsmol-v.a
    ${FILAMENT_LIB_DIR}/libuberzlib.a
    ${FILAMENT_LIB_DIR}/libgltfio_core.a
    ${FILAMENT_LIB_DIR}/libuberarchive.a
    ${FILAMENT_LIB_DIR}/libstb.a
    ${FILAMENT_LIB_DIR}/libdracodec.a
    ${FILAMENT_LIB_DIR}/libmeshoptimizer.a
    ${FILAMENT_LIB_DIR}/libktxreader.a
    ${FILAMENT_LIB_DIR}/libbasis_transcoder.a
)

# --- Library -----------------------------------------------------------------
set(TARGET_AR_SOURCES
    AssetReader.cpp
    FilamentRenderer.cpp
    GltfLoader.cpp
    Lighting.cpp
    RenderPipeline.cpp
    RenderThread.cpp
    NativeBridge.cpp
    ModelViewer.cpp
    ModelViewerBridge.cpp
)

add_library(${CMAKE_PROJECT_NAME} SHARED
    ${TARGET_AR_SOURCES}
    CrossPlatform/AppController.cpp # Vuforia sample code, adapted (runtime license key, no default target)
)

# Warnings only for our own code: the Vuforia sample is not ours to clean up.
set_source_files_properties(${TARGET_AR_SOURCES} PROPERTIES COMPILE_OPTIONS "-Wall;-Wextra")

target_include_directories(${CMAKE_PROJECT_NAME} PRIVATE CrossPlatform)
target_include_directories(${CMAKE_PROJECT_NAME} SYSTEM PRIVATE
    ${VUFORIA_ENGINE}/build/include
    ${FILAMENT_ROOT}/include
)

target_link_libraries(${CMAKE_PROJECT_NAME}
    ${ANDROID_LIBRARY}
    ${LOG_LIBRARY}
    ${GLES3_LIBRARY}
    ${EGL_LIBRARY}
    VUFORIA_LIBRARY
    -Wl,--start-group
    ${FILAMENT_LIBS}
    -Wl,--end-group
)

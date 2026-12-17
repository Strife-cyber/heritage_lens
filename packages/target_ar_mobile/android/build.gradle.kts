group = "org.strifecyber.target_ar_mobile"
version = "1.0-SNAPSHOT"

buildscript {
    val kotlinVersion = "2.4.20"
    repositories {
        google()
        mavenCentral()
    }

    dependencies {
        classpath("com.android.tools.build:gradle:9.3.1")
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlinVersion")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

plugins {
    id("com.android.library")
}

// Neither SDK ships with this package: every app developer downloads them (see the README).
// Set the gradle property (-PvuforiaSdkDir=...) or the environment variable; the last value is the
// default on the machine this was developed on and must not be relied on elsewhere.
fun sdkDir(property: String, environment: String, fallback: String): String =
    (findProperty(property) as String?) ?: System.getenv(environment) ?: fallback

val vuforiaSdkDir = sdkDir("vuforiaSdkDir", "VUFORIA_SDK_DIR", "C:/Users/dunam/Downloads/vuforia-sdk-android-11-4-4")
val filamentRoot = sdkDir("filamentRoot", "FILAMENT_ROOT", "C:/Users/dunam/third_party/filament/v1.77.1")

android {
    namespace = "org.strifecyber.target_ar_mobile"

    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    sourceSets {
        getByName("main") {
            java.srcDirs("src/main/kotlin")
        }
        getByName("test") {
            java.srcDirs("src/test/kotlin")
        }
    }

    defaultConfig {
        // Applied to the app that uses the plugin.
        consumerProguardFiles("consumer-rules.pro")

        // Android 10: the lowest Vuforia supports, and the ImageReader-backed Flutter SurfaceProducer needs it too.
        minSdk = 29

        ndk {
            // Vuforia's native library and the linked Filament libraries are arm64-v8a only. An app using this
            // package must build only that ABI (ndk.abiFilters, and disable-abi-filtering=true in its
            // gradle.properties so that the Flutter Gradle plugin does not add the others back).
            abiFilters += "arm64-v8a"
        }

        externalNativeBuild {
            cmake {
                // Filament's prebuilts are libc++; two static copies in one process is unsafe.
                arguments += "-DANDROID_STL=c++_shared"
                arguments += "-DVUFORIA_ENGINE=$vuforiaSdkDir"
                arguments += "-DFILAMENT_ROOT=$filamentRoot"
            }
        }
    }

    externalNativeBuild {
        cmake {
            path = file("../src/CMakeLists.txt")
            version = "3.22.1"
        }
    }

    testOptions {
        unitTests {
            isIncludeAndroidResources = true
            all {
                it.useJUnitPlatform()

                it.outputs.upToDateWhen { false }

                it.testLogging {
                    events("passed", "skipped", "failed", "standardOut", "standardError")
                    showStandardStreams = true
                }
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // Vuforia's Java side: its native library calls back into these classes, so the app has to carry them.
    implementation(files("$vuforiaSdkDir/build/java/VuforiaEngine.jar"))

    testImplementation("org.jetbrains.kotlin:kotlin-test")
    testImplementation("org.mockito:mockito-core:5.0.0")
}

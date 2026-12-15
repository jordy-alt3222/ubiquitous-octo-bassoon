import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "dev.crtplayer"
    compileSdk = 36

    defaultConfig {
        applicationId = "dev.crtplayer"
        minSdk = 30          // Surface.setFrameRate (judder-free 24p) needs API 30
        targetSdk = 36       // Android 16, which the Pixel 10 ships with
        versionCode = 1
        versionName = "1.0"
    }

    buildTypes {
        debug {
            // Signed automatically with the SDK's debug keystore - no release key needed.
            isMinifyEnabled = false
        }
        release {
            isMinifyEnabled = false
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    lint {
        abortOnError = false
        checkReleaseBuilds = false
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

dependencies {
    val media3 = "1.8.0"
    implementation("androidx.media3:media3-exoplayer:$media3")
    implementation("androidx.media3:media3-exoplayer-hls:$media3")
    implementation("androidx.media3:media3-exoplayer-dash:$media3")
    implementation("androidx.media3:media3-ui:$media3")       // SubtitleView only
    implementation("androidx.annotation:annotation:1.9.1")
}

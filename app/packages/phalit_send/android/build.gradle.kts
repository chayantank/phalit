// A plain Java library: no Kotlin plugin needed. AGP comes from the app's settings (Flutter's plugin loader).
plugins {
    id("com.android.library")
}

repositories {
    google()
    mavenCentral()
}

android {
    namespace = "io.github.chayantank.phalit_send"
    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        minSdk = 21
    }

    dependencies {
        // FileProvider; the version share_plus already brings in
        implementation("androidx.core:core:1.16.0")
    }
}

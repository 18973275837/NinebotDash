import java.util.Properties

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
}

val keystorePropsFile = rootProject.file("keystore.properties")
val keystoreProps = Properties().apply {
    if (keystorePropsFile.exists()) {
        keystorePropsFile.inputStream().use { load(it) }
    }
}

android {
    namespace = "com.zyfzsi.ninebotdash"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.zyfzsi.ninebotdash"
        minSdk = 26
        targetSdk = 35
        versionCode = 21
        versionName = "1.5.1"

        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }

    signingConfigs {
        if (keystorePropsFile.exists()) {
            create("release") {
                storeFile = rootProject.file(keystoreProps.getProperty("storeFile"))
                storePassword = keystoreProps.getProperty("storePassword")
                keyAlias = keystoreProps.getProperty("keyAlias")
                keyPassword = keystoreProps.getProperty("keyPassword")
                enableV1Signing = true
                enableV2Signing = true
                enableV3Signing = true
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
        }
        debug {
            isMinifyEnabled = false
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_1_8
        targetCompatibility = JavaVersion.VERSION_1_8
    }

    buildFeatures {
        compose = true
        buildConfig = true
    }

    packaging {
        resources {
            excludes += "/META-INF/{AL2.0,LGPL2.1}"
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_1_8)
    }
}

// Automatically sync single-source-of-truth iOS DashCanvas themes -> Android Kotlin before compiling
val syncThemes = tasks.register<Exec>("syncThemes") {
    group = "ninebotdash"
    description = "Sync Swift DashCanvas themes from Sources/NinebotDashCore/Themes into Android Kotlin"
    workingDir = rootProject.projectDir.parentFile
    commandLine("python3", "Tools/sync_themes.py")
    inputs.files(fileTree(File(rootProject.projectDir.parentFile, "Sources/NinebotDashCore/Themes")) {
        include("*.swift")
    })
    val resRoot = File(rootProject.projectDir.parentFile, "Sources/NinebotDashCore/Resources")
    if (resRoot.isDirectory) {
        inputs.files(fileTree(resRoot) {
            include("**/*.png")
        })
    }
    inputs.file(File(rootProject.projectDir.parentFile, "Tools/sync_themes.py"))
    outputs.dir(file("src/main/java/com/zyfzsi/ninebotdash/renderer/generated"))
}

tasks.configureEach {
    if ((name.startsWith("compile") && name.endsWith("Kotlin")) ||
        (name.startsWith("merge") && name.endsWith("Assets")) ||
        (name.startsWith("generate") && name.endsWith("Assets"))
    ) {
        dependsOn(syncThemes)
    }
}

dependencies {
    implementation(project(":core"))

    implementation("androidx.core:core-ktx:1.15.0")
    implementation("androidx.lifecycle:lifecycle-runtime-ktx:2.8.7")
    implementation("androidx.lifecycle:lifecycle-runtime-compose:2.8.7")
    implementation("androidx.activity:activity-compose:1.9.3")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.9.0")

    val composeBom = platform("androidx.compose:compose-bom:2024.11.00")
    implementation(composeBom)
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.ui:ui-graphics")
    implementation("androidx.compose.ui:ui-tooling-preview")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.compose.material:material-icons-extended")

    debugImplementation("androidx.compose.ui:ui-tooling")
    testImplementation(kotlin("test"))
    testImplementation("junit:junit:4.13.2")
}

import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseSigning = keystorePropertiesFile.exists().also { exists ->
    if (exists) {
        FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
    }
} && listOf("storeFile", "storePassword", "keyAlias", "keyPassword").all { key ->
    !keystoreProperties.getProperty(key).isNullOrBlank()
}

val requestedTasks = gradle.startParameter.taskNames.map { it.lowercase() }
val isPublicReleaseRequested = requestedTasks.any { taskName ->
    taskName.contains("publicrelease") ||
        (taskName.contains("public") && taskName.contains("release"))
}
if (isPublicReleaseRequested && !hasReleaseSigning) {
    throw GradleException(
        "Assinatura ausente para o build release do flavor 'public' (Peladex). " +
            "Crie o arquivo android/key.properties com storeFile, storePassword, " +
            "keyAlias e keyPassword (veja docs/BUILD_PUBLIC_ANDROID.md)."
    )
}

android {
    namespace = "com.example.app_do_fut"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.example.app_do_fut"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "app"

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                val storeFilePath = keystoreProperties.getProperty("storeFile")
                val resolvedStoreFile = file(storeFilePath).let { candidate ->
                    if (candidate.exists()) candidate else rootProject.file(storeFilePath)
                }
                if (isPublicReleaseRequested && !resolvedStoreFile.exists()) {
                    throw GradleException(
                        "Arquivo keystore não encontrado em '$storeFilePath' (definido em android/key.properties). " +
                            "Verifique o caminho antes de gerar o release do flavor 'public' (Peladex)."
                    )
                }
                storeFile = resolvedStoreFile
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    productFlavors {
        create("personal") {
            dimension = "app"
            applicationId = "com.example.app_do_fut"
            resValue("string", "app_name", "Peladex PRO")
            // O flavor personal em release continua usando a assinatura de debug
            // para instalar por cima do app já existente no aparelho do Enzo.
            signingConfig = signingConfigs.getByName("debug")
        }
        create("public") {
            dimension = "app"
            applicationId = "io.github.enzzodani.peladex"
            resValue("string", "app_name", "Peladex")
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }

    buildTypes {
        release {
            // Não definimos signingConfig aqui para que cada productFlavor aplique
            // sua própria assinatura (personal = debug, public = android/key.properties).
        }
    }
}

flutter {
    source = "../.."
}

plugins {
    id("com.android.application")
    id("kotlin-android")
    // Le plugin Google Services pour faire le lien avec Firebase
    id("com.google.gms.google-services")
    // Le Flutter Gradle Plugin doit être appliqué après Android et Kotlin
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.dealgo.app"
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
        applicationId = "com.dealgo.app"
        // minSdk 23 est idéal pour les fonctionnalités modernes et Firebase
        minSdk = flutter.minSdkVersion 
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
            // Recommandé pour Firebase en production :
            isMinifyEnabled = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // 1. Importation du Firebase BoM (Bill of Materials)
    // Cela gère automatiquement les versions de tous les services Firebase
    implementation(platform("com.google.firebase:firebase-bom:33.0.0"))
    
    // 2. Ajout des services Firebase
    // On ne met pas de version ici car le BoM s'en occupe
    implementation("com.google.firebase:firebase-analytics")
    
    // Décommente ces lignes quand tu seras prêt à coder l'Auth et la DB :
    // implementation("com.google.firebase:firebase-auth")
    // implementation("com.google.firebase:firebase-firestore")
}

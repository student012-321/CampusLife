allprojects {
    repositories {
        // Google + Maven Central first: androidx libraries are found here, so the
        // (sometimes broken) mirrors below are never asked for them.
        google()
        mavenCentral()
        maven { url = uri("https://maven.aliyun.com/repository/google") }
        maven { url = uri("https://maven.aliyun.com/repository/public") }
        maven { url = uri("https://storage.googleapis.com/download.flutter.io") }
        maven { url = uri("https://storage.flutter-io.cn/download.flutter.io") }
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

// Some plugins (e.g. file_picker) ask for platform 34 / build-tools 35, which are
// not installed on this machine. Compile every plugin with the installed
// platform 36 and build-tools 36.0.0 instead.
subprojects {
    if (name != "app") {
        val forceInstalledSdk = Action<Project> {
            val android = extensions.findByName("android")
            if (android != null) {
                try {
                    try {
                        android.javaClass
                            .getMethod("compileSdkVersion", Int::class.javaPrimitiveType)
                            .invoke(android, 36)
                    } catch (e: NoSuchMethodException) {
                        android.javaClass
                            .getMethod("setCompileSdk", Integer::class.java)
                            .invoke(android, 36)
                    }
                    android.javaClass
                        .getMethod("setBuildToolsVersion", String::class.java)
                        .invoke(android, "36.0.0")
                } catch (e: Exception) {
                    println("SDK override failed for $name: $e")
                }
            }
        }
        if (state.executed) {
            forceInstalledSdk.execute(this)
        } else {
            afterEvaluate(forceInstalledSdk)
        }
    }
}

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
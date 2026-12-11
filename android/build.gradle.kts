allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

// Align Java/Kotlin JVM targets across Flutter plugin subprojects (AGP 9+).
// :app is intentionally excluded — see comment below.
subprojects {
    // :app configures its own compileOptions in its own build.gradle.kts, and
    // evaluationDependsOn(":app") above causes :app to finish evaluating before
    // this block runs for it — calling afterEvaluate on it here would throw
    // "Cannot run Project.afterEvaluate(Action) when the project is already
    // evaluated." So we skip :app and only align the *other* subprojects
    // (Flutter plugin modules like tflite_flutter).
    if (project.path == ":app") return@subprojects

    afterEvaluate {
        extensions.findByType<com.android.build.gradle.BaseExtension>()?.let { android ->
            // Set directly — do NOT read the value first. AGP 9's
            // sourceCompatibility/targetCompatibility are lazy properties that
            // throw "not yet finalized" if read before their internal
            // finalization point, even inside afterEvaluate.
            android.compileOptions.sourceCompatibility = JavaVersion.VERSION_17
            android.compileOptions.targetCompatibility = JavaVersion.VERSION_17

            // Some Flutter plugins hardcode an older compileSdk; keep them
            // aligned with the app so their AndroidX dependencies pass AAR metadata checks.
            android.compileSdkVersion(37)
        }

        tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
            compilerOptions {
                jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
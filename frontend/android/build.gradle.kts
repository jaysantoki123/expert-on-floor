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

// Force library subprojects (e.g. file_picker) to compileSdk 36 via AGP Variant API finalizeDsl
subprojects {
    plugins.withId("com.android.library") {
        val androidComponents = extensions.findByType(
            com.android.build.api.variant.LibraryAndroidComponentsExtension::class.java
        )
        androidComponents?.finalizeDsl { ext ->
            ext.compileSdk = 36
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
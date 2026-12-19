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
    // Some transitive plugins still declare compileSdk = 35 while only SDK 36
    // is installed on this build machine. Normalize to the installed SDK.
    fun normalizeCompileSdk(project: Project) {
        val androidExt = project.extensions.findByName("android") ?: return
        val setter = androidExt.javaClass.methods.firstOrNull { method ->
            (method.name == "setCompileSdk" || method.name == "compileSdkVersion") &&
                method.parameterTypes.size == 1 &&
                (method.parameterTypes[0] == Int::class.javaPrimitiveType ||
                    method.parameterTypes[0] == Int::class.javaObjectType)
        }
        if (setter != null) {
            setter.invoke(androidExt, 36)
        }
    }
    if (project.state.executed) {
        normalizeCompileSdk(project)
    } else {
        project.afterEvaluate { normalizeCompileSdk(project) }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

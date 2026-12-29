import java.net.URI;
import java.nio.file.*;
import java.nio.file.attribute.PosixFilePermissions;
import java.util.Map;

/** Replaces one file inside a zip: java PutInZip.java ZIP ENTRY FILE. "jar u" would drop the run permission of gradlew. */
class PutInZip {
	public static void main(String[] args) throws Exception {
		URI zip = URI.create("jar:" + Path.of(args[0]).toAbsolutePath().toUri());
		try (FileSystem fs = FileSystems.newFileSystem(zip, Map.of("enablePosixFileAttributes", "true"))) {
			Files.copy(Path.of(args[2]), fs.getPath(args[1]), StandardCopyOption.REPLACE_EXISTING);
			Files.setPosixFilePermissions(fs.getPath(args[1]), PosixFilePermissions.fromString("rw-r--r--"));
			Files.setPosixFilePermissions(fs.getPath("gradlew"), PosixFilePermissions.fromString("rwxr-xr-x"));
		}
	}
}

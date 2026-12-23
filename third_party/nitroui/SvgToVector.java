import com.android.ide.common.vectordrawable.Svg2Vector;
import java.io.IOException;
import java.io.OutputStream;
import java.nio.file.DirectoryStream;
import java.nio.file.Files;
import java.nio.file.Path;

/** Turns the SVG files in the first directory into vector drawables in the second one. */
public class SvgToVector
{
    public static void main(String[] args) throws IOException
    {
        Path drawables = Files.createDirectories(Path.of(args[1]));
        try (DirectoryStream<Path> images = Files.newDirectoryStream(Path.of(args[0]), "*.svg")) {
            for (Path svg : images) {
                String name = svg.getFileName().toString().replaceFirst("svg$", "xml");
                try (OutputStream out = Files.newOutputStream(drawables.resolve(name))) {
                    String problems = Svg2Vector.parseSvgToXml(svg, out);
                    if (!problems.isBlank()) {
                        throw new IOException("Cannot convert " + svg + ": " + problems);
                    }
                }
            }
        }
    }
}

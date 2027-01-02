package %{package};

import android.content.Context;
import android.content.Intent;
import org.kivy.android.PythonService;

public class Service%{name} extends PythonService {
    @Override
    public int startType() {
        return %{start_type};
    }

    @Override
    protected int getServiceId() {
        return %{service_id};
    }

    public static void start(Context ctx, String pythonServiceArgument) {
        Intent intent = getDefaultIntent(ctx, pythonServiceArgument);
        ctx.startService(intent);
    }

    public static void stop(Context ctx) {
        Intent intent = new Intent(ctx, Service%{name}.class);
        ctx.stopService(intent);
    }

    public static Intent getDefaultIntent(Context ctx, String pythonServiceArgument) {
        Intent intent = new Intent(ctx, Service%{name}.class);
        String argument = ctx.getFilesDir().getAbsolutePath() + "/app";
        intent.putExtra("androidPrivate", ctx.getFilesDir().getAbsolutePath());
        intent.putExtra("androidArgument", argument);
        intent.putExtra("serviceEntrypoint", "%{entrypoint}");
        intent.putExtra("pythonName", "%{name}");
        intent.putExtra("pythonHome", argument);
        intent.putExtra("pythonPath", argument + ":" + argument + "/lib");
        intent.putExtra("serviceStartAsForeground", "%{foreground}");
        intent.putExtra("serviceTitle", "%{title}");
        intent.putExtra("serviceDescription", "");
        intent.putExtra("pythonServiceArgument", pythonServiceArgument);
        intent.putExtra("smallIconName", "ic_launcher");
        return intent;
    }

    @Override
    protected Intent getThisDefaultIntent(Context ctx, String pythonServiceArgument) {
        return getDefaultIntent(ctx, pythonServiceArgument);
    }
}

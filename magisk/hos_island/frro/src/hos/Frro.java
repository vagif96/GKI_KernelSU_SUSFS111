package hos;

import java.lang.reflect.Field;
import java.lang.reflect.InvocationTargetException;
import java.lang.reflect.Method;
import java.util.List;

/*
 * Registers / unregisters a fabricated overlay (FRRO) with a DIMENSION value.
 * "cmd overlay fabricate" only accepts integer types (16..31), so a dimen
 * cannot be overridden from the shell. Run as root via app_process:
 *   CLASSPATH=frro.jar app_process /system/bin hos.Frro set NAME TARGET PKG:dimen/RES DP
 *   CLASSPATH=frro.jar app_process /system/bin hos.Frro del NAME TARGET
 * The overlay is owned by com.android.shell (same as cmd overlay fabricate),
 * so it is enabled/disabled with: cmd overlay enable --user 0 com.android.shell:NAME
 */
public class Frro {
    static final String OWNER = "com.android.shell";
    static final int TYPE_DIMENSION = 5;
    static final int UNIT_DIP = 1;

    public static void main(String[] a) {
        int rc = 0;
        try {
            if (a.length >= 5 && a[0].equals("set")) {
                String how = register(a[1], a[2], a[3], Integer.parseInt(a[4]));
                System.out.println("ok " + how);
            } else if (a.length >= 3 && a[0].equals("del")) {
                unregister(a[1], a[2]);
                System.out.println("ok del");
            } else {
                System.out.println("error: usage set NAME TARGET RES DP | del NAME TARGET");
                rc = 2;
            }
        } catch (Throwable t) {
            System.out.println("error: " + describe(t));
            rc = 1;
        }
        System.exit(rc);
    }

    static String describe(Throwable t) {
        StringBuilder sb = new StringBuilder();
        while (t != null) {
            if (t instanceof InvocationTargetException && t.getCause() != null) {
                t = t.getCause();
                continue;
            }
            if (sb.length() > 0) sb.append(" <- ");
            sb.append(t.getClass().getName());
            if (t.getMessage() != null) sb.append(": ").append(t.getMessage());
            t = t.getCause();
        }
        return sb.toString();
    }

    static Object newOverlay(String name, String target) throws Exception {
        Class<?> fo = Class.forName("android.content.om.FabricatedOverlay");
        Object o = fo.getConstructor(String.class, String.class).newInstance(name, target);
        fo.getMethod("setOwningPackage", String.class).invoke(o, OWNER);
        fo.getMethod("setTargetOverlayable", String.class).invoke(o, "");
        return o;
    }

    /* Same encoding as TypedValue.createComplexDimension for whole numbers:
       mantissa << 8, radix 23p0 (0), unit in the low 4 bits. */
    static int complexDip(int dp) {
        return (dp << 8) | UNIT_DIP;
    }

    static String register(String name, String target, String res, int dp) throws Exception {
        if (dp < 0 || dp > 64) throw new IllegalArgumentException("dp out of range: " + dp);
        Class<?> fo = Class.forName("android.content.om.FabricatedOverlay");
        Object o = newOverlay(name, target);
        String how;
        Method m = null;
        try {
            m = fo.getMethod("setResourceValue", String.class, float.class, int.class, String.class);
        } catch (NoSuchMethodException e) {
            m = null;
        }
        if (m != null) {
            m.invoke(o, res, (float) dp, UNIT_DIP, null);
            how = "api";
        } else {
            Field f = fo.getDeclaredField("mOverlay");
            f.setAccessible(true);
            Object internal = f.get(o);
            @SuppressWarnings("unchecked")
            List<Object> entries = (List<Object>) internal.getClass().getField("entries").get(internal);
            Class<?> ec = Class.forName("android.os.FabricatedOverlayInternalEntry");
            Object e = ec.getConstructor().newInstance();
            ec.getField("resourceName").set(e, res);
            ec.getField("dataType").setInt(e, TYPE_DIMENSION);
            ec.getField("data").setInt(e, complexDip(dp));
            entries.add(e);
            how = "entry";
        }
        commit("registerFabricatedOverlay", fo, o);
        return how;
    }

    static void unregister(String name, String target) throws Exception {
        Class<?> fo = Class.forName("android.content.om.FabricatedOverlay");
        Object o = newOverlay(name, target);
        Object id = fo.getMethod("getIdentifier").invoke(o);
        commit("unregisterFabricatedOverlay", Class.forName("android.content.om.OverlayIdentifier"), id);
    }

    static void commit(String request, Class<?> argType, Object arg) throws Exception {
        Class<?> bc = Class.forName("android.content.om.OverlayManagerTransaction$Builder");
        Object b = bc.getConstructor().newInstance();
        bc.getMethod(request, argType).invoke(b, arg);
        Object tx = bc.getMethod("build").invoke(b);

        Class<?> sm = Class.forName("android.os.ServiceManager");
        Object binder = sm.getMethod("getService", String.class).invoke(null, "overlay");
        if (binder == null) throw new IllegalStateException("overlay service not found");
        Class<?> ib = Class.forName("android.os.IBinder");
        Object iom = Class.forName("android.content.om.IOverlayManager$Stub")
                .getMethod("asInterface", ib).invoke(null, binder);
        Class<?> iomc = Class.forName("android.content.om.IOverlayManager");
        Class<?> txc = Class.forName("android.content.om.OverlayManagerTransaction");
        iomc.getMethod("commit", txc).invoke(iom, tx);
    }
}

package com.t385.vaoubuntu;

import android.app.Activity;
import android.app.AlertDialog;
import android.os.Bundle;
import android.widget.Toast;

public class MainActivity extends Activity {
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        new AlertDialog.Builder(this)
            .setTitle("Vào Ubuntu 24.04")
            .setMessage("Chuyển cờ boot sang Ubuntu và khởi động lại ngay?")
            .setPositiveButton("Vào Ubuntu", (dialog, which) -> rebootToUbuntu())
            .setNegativeButton("Hủy", (dialog, which) -> finish())
            .setOnCancelListener(dialog -> finish())
            .show();
    }

    private void rebootToUbuntu() {
        new Thread(() -> {
            try {
                Process p = new ProcessBuilder(
                    "su", "-c",
                    "printf '\\x02' | dd of=/dev/block/by-name/param bs=1 count=1 conv=notrunc && sync && reboot"
                ).redirectErrorStream(true).start();
                int code = p.waitFor();
                if (code != 0) {
                    runOnUiThread(() -> {
                        Toast.makeText(
                            this,
                            "Không chạy được root (mã " + code + "). Hãy cấp quyền Root cho Vào Ubuntu trong KernelSU!",
                            Toast.LENGTH_LONG
                        ).show();
                        finish();
                    });
                }
            } catch (Exception e) {
                runOnUiThread(() -> {
                    Toast.makeText(this, "Lỗi: " + e.getMessage(), Toast.LENGTH_LONG).show();
                    finish();
                });
            }
        }).start();
    }
}

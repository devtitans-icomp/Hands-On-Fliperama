package com.fliperama.launcher;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;
import android.widget.TextView;

public class KioskActivity extends Activity {
    private static final String GAME_PACKAGE = "com.retroarch";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        TextView msg = new TextView(this);
        msg.setText("Fliperama\nAbrindo o jogo...");
        msg.setTextSize(28);
        msg.setGravity(android.view.Gravity.CENTER);
        setContentView(msg);
    }

    @Override
    protected void onResume() {
        super.onResume();
        launchGame();
    }

    private void launchGame() {
        Intent i = getPackageManager().getLaunchIntentForPackage(GAME_PACKAGE);
        if (i == null) {
            return; // RetroArch nao instalado: fica na mensagem
        }
        i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        startActivity(i);
    }
}

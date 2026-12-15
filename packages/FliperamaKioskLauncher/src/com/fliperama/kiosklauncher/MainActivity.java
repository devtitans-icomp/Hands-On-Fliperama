/*
 * SPDX-License-Identifier: Apache-2.0
 *
 * Launcher kiosk do Hands-On-Fliperama (issue #24).
 *
 * Responsabilidades:
 *   1. Resolver CATEGORY_HOME para que o Android nao fique preso em
 *      "Android esta iniciando..." depois que o Launcher3QuickStep sai da imagem.
 *   2. Abrir o emulador homologado assim que o armazenamento do usuario estiver
 *      disponivel.
 *   3. Relancar o emulador se ele morrer ou se o usuario sair dele.
 *   4. Abrir o Settings sob demanda tecnica, sem reflashear a imagem.
 */
package com.fliperama.kiosklauncher;

import android.app.Activity;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemProperties;
import android.os.UserManager;
import android.util.Log;

public class MainActivity extends Activity {

    private static final String TAG = "FliperamaKiosk";

    /** Emulador homologado na issue #7. */
    private static final String EMULADOR_PACOTE = "com.retroarch.aarch64";
    private static final String EMULADOR_ACTIVITY =
            "com.retroarch.browser.mainmenu.MainMenuActivity";

    /**
     * Modo de manutencao. Com `adb shell setprop debug.fliperama.maintenance 1`
     * o launcher para de relancar o emulador e abre o Settings, permitindo
     * acesso tecnico sem regravar o cartao.
     */
    private static final String PROP_MANUTENCAO = "debug.fliperama.maintenance";

    /**
     * Se o emulador nao conseguir subir, nao adianta tentar em loop apertado:
     * isso aquece a CPU e enche o logcat. Espaca as tentativas.
     */
    private static final long INTERVALO_MINIMO_MS = 2000L;
    private static final long ESPERA_APOS_FALHA_MS = 5000L;

    private final Handler handler = new Handler(Looper.getMainLooper());
    private long ultimaTentativa = 0L;
    private BroadcastReceiver receptorDesbloqueio;

    @Override
    protected void onCreate(Bundle estado) {
        super.onCreate(estado);
        // Sem setContentView de proposito: a tela do launcher nunca deve ser
        // vista. O tema fullscreen escuro cobre o intervalo ate o emulador abrir.
    }

    @Override
    protected void onResume() {
        super.onResume();

        if (manutencaoAtiva()) {
            Log.i(TAG, "Modo de manutencao ativo: abrindo Settings em vez do emulador.");
            abrirSettings();
            return;
        }

        if (usuarioDesbloqueado()) {
            abrirEmulador();
        } else {
            // Direct Boot: antes de ACTION_USER_UNLOCKED o emulador nem esta
            // instalado para o usuario 0, entao nao adianta tentar abrir.
            Log.i(TAG, "Usuario ainda bloqueado (Direct Boot). Aguardando desbloqueio.");
            registrarEsperaDesbloqueio();
        }
    }

    @Override
    protected void onDestroy() {
        cancelarEsperaDesbloqueio();
        handler.removeCallbacksAndMessages(null);
        super.onDestroy();
    }

    // ------------------------------------------------------------------ estado

    private boolean manutencaoAtiva() {
        return SystemProperties.getBoolean(PROP_MANUTENCAO, false);
    }

    private boolean usuarioDesbloqueado() {
        UserManager um = getSystemService(UserManager.class);
        return um == null || um.isUserUnlocked();
    }

    // ----------------------------------------------------------------- acoes

    private void abrirEmulador() {
        long agora = System.currentTimeMillis();
        if (agora - ultimaTentativa < INTERVALO_MINIMO_MS) {
            // onResume pode disparar varias vezes em sequencia durante a
            // transicao; nao relanca o emulador em rajada.
            return;
        }
        ultimaTentativa = agora;

        Intent intent = new Intent(Intent.ACTION_MAIN);
        intent.setClassName(EMULADOR_PACOTE, EMULADOR_ACTIVITY);
        intent.addCategory(Intent.CATEGORY_LAUNCHER);
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK
                | Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED
                | Intent.FLAG_ACTIVITY_NO_ANIMATION);

        try {
            startActivity(intent);
            Log.i(TAG, "Emulador iniciado: " + EMULADOR_PACOTE);
        } catch (Exception e) {
            // Nao derruba o launcher: se ele morrer, o Android fica sem HOME.
            Log.e(TAG, "Falha ao iniciar o emulador. Nova tentativa em "
                    + (ESPERA_APOS_FALHA_MS / 1000) + "s.", e);
            handler.postDelayed(this::tentarDeNovo, ESPERA_APOS_FALHA_MS);
        }
    }

    private void tentarDeNovo() {
        ultimaTentativa = 0L;
        if (!manutencaoAtiva() && usuarioDesbloqueado()) {
            abrirEmulador();
        }
    }

    private void abrirSettings() {
        Intent intent = new Intent(android.provider.Settings.ACTION_SETTINGS);
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        try {
            startActivity(intent);
        } catch (Exception e) {
            Log.e(TAG, "Falha ao abrir o Settings. Ele foi removido da imagem?", e);
        }
    }

    // ------------------------------------------------------------ Direct Boot

    private void registrarEsperaDesbloqueio() {
        if (receptorDesbloqueio != null) {
            return;
        }
        receptorDesbloqueio = new BroadcastReceiver() {
            @Override
            public void onReceive(Context contexto, Intent intent) {
                Log.i(TAG, "Usuario desbloqueado: abrindo o emulador.");
                cancelarEsperaDesbloqueio();
                abrirEmulador();
            }
        };
        registerReceiver(receptorDesbloqueio,
                new IntentFilter(Intent.ACTION_USER_UNLOCKED));
    }

    private void cancelarEsperaDesbloqueio() {
        if (receptorDesbloqueio != null) {
            try {
                unregisterReceiver(receptorDesbloqueio);
            } catch (IllegalArgumentException ignorado) {
                // Ja desregistrado.
            }
            receptorDesbloqueio = null;
        }
    }
}

package com.tursinalabs.kelola

import android.app.Activity
import android.content.Intent
import android.os.Bundle

/**
 * M60.2: receives a `.kelola` file from "Open with" (VIEW) or the share sheet
 * (SEND) and passes it to [MainActivity], then closes. It shows nothing.
 *
 * The other app starts this activity inside its own task. If that started
 * MainActivity itself, a second copy of Kelola would run there, apart from
 * the one showing the setup code. NEW_TASK with CLEAR_TOP and SINGLE_TOP
 * finds the Kelola already open, or starts it.
 *
 * MainActivity stays `singleTop`: Play Billing can cancel a purchase under
 * `singleTask` when the user leaves the app and comes back.
 */
class IncomingFileActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (IncomingFileReader.isFileIntent(intent)) {
            val forward = forward(intent)
            try {
                startActivity(forward)
            } catch (e: SecurityException) {
                // The sender gave no read access, so there is none to pass
                // on. Without it MainActivity shows its "can't read" message.
                forward.flags = forward.flags and
                    Intent.FLAG_GRANT_READ_URI_PERMISSION.inv()
                startActivity(forward)
            }
        }
        finish()
    }

    /**
     * A new intent with the file only: no other extras or flags from the
     * sender. The read grant ends with this activity, so it is passed on.
     */
    private fun forward(from: Intent): Intent =
        Intent(this, MainActivity::class.java).apply {
            action = from.action
            if (from.action == Intent.ACTION_SEND) {
                type = from.type
                putExtra(Intent.EXTRA_STREAM, IncomingFileReader.streamOf(from))
            } else {
                setDataAndType(from.data, from.type)
            }
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_GRANT_READ_URI_PERMISSION
        }
}

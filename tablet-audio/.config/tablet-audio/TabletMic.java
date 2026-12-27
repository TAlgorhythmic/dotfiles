import android.media.AudioFormat;
import android.media.AudioRecord;
import android.media.MediaRecorder;
import android.os.Looper;
import android.os.Process;
import java.io.FileDescriptor;
import java.io.FileOutputStream;
import java.io.IOException;

/** Writes the tablet's microphone to stdout as s16le mono PCM. */
public class TabletMic {
    static final int RATE = 44100, CHUNK_BYTES = 256 * 2;

    public static void main(String[] args) throws IOException, ReflectiveOperationException {
        try {
            Process.setThreadPriority(Process.THREAD_PRIORITY_URGENT_AUDIO);
        } catch (RuntimeException e) {
            System.err.println("no audio priority: " + e);
        }

        // AudioRecord segfaults without a current application to take its package name from.
        Looper.prepareMainLooper();
        Class.forName("android.app.ActivityThread").getMethod("systemMain").invoke(null);

        int minBytes = AudioRecord.getMinBufferSize(RATE, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT);
        AudioRecord record = new AudioRecord(MediaRecorder.AudioSource.MIC, RATE,
            AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, minBytes * 2);
        record.startRecording();

        FileOutputStream out = new FileOutputStream(FileDescriptor.out);
        byte[] chunk = new byte[CHUNK_BYTES];
        for (int n; (n = record.read(chunk, 0, chunk.length)) > 0; ) out.write(chunk, 0, n);
        // Exiting non-cleanly on a read error lets the PC side restart the stream.
        System.exit(1);
    }
}

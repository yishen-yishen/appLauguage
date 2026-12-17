package demo.language;

public class Demo extends android.app.Activity {
    @Override protected void onCreate(android.os.Bundle state) {
        super.onCreate(state);
        android.widget.TextView text = new android.widget.TextView(this);
        text.setGravity(android.view.Gravity.CENTER);
        text.setTextSize(36);
        text.setText(R.string.hello);
        setContentView(text);
    }
}

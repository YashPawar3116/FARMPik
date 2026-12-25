package com.farmpik.mobile;

import android.Manifest;
import android.app.Activity;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.net.Uri;
import android.os.Bundle;
import android.speech.RecognizerIntent;
import android.speech.tts.TextToSpeech;
import android.speech.tts.UtteranceProgressListener;
import android.webkit.*;
import android.view.View;
import android.widget.FrameLayout;
import androidx.webkit.WebViewAssetLoader;
import org.json.JSONObject;
import java.util.ArrayList;
import java.util.Locale;

public class MainActivity extends Activity {
    private static final String ORIGIN="https://appassets.androidplatform.net";
    private WebView web;
    private TextToSpeech tts;
    private boolean ttsReady=false;
    private String pendingLanguage="en";
    private GeolocationPermissions.Callback geo;
    private String geoOrigin;
    private PermissionRequest camera;
    private ValueCallback<Uri[]> fileCallback;
    private int utteranceCounter=0;
    private boolean destroyed=false;

    @Override public void onCreate(Bundle state){
        super.onCreate(state);
        getWindow().setStatusBarColor(Color.rgb(18,56,37));
        if(android.os.Build.VERSION.SDK_INT>=30)getWindow().setDecorFitsSystemWindows(false);
        web=new WebView(this);
        FrameLayout root=new FrameLayout(this);root.addView(web,new FrameLayout.LayoutParams(-1,-1));setContentView(root);
        root.setOnApplyWindowInsetsListener((v,i)->{
            if(android.os.Build.VERSION.SDK_INT>=30){
                android.graphics.Insets bars=i.getInsets(android.view.WindowInsets.Type.systemBars()|android.view.WindowInsets.Type.ime());
                root.setPadding(bars.left,bars.top,bars.right,bars.bottom);
            }else root.setPadding(0,0,0,0);
            return i;
        });
        WebViewAssetLoader assets=new WebViewAssetLoader.Builder().addPathHandler("/assets/",new WebViewAssetLoader.AssetsPathHandler(this)).build();
        WebSettings settings=web.getSettings();
        settings.setJavaScriptEnabled(true);settings.setDomStorageEnabled(true);settings.setGeolocationEnabled(true);
        settings.setAllowFileAccess(false);settings.setAllowContentAccess(true);settings.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);
        web.setWebViewClient(new WebViewClient(){
            @Override public WebResourceResponse shouldInterceptRequest(WebView v,WebResourceRequest r){return assets.shouldInterceptRequest(r.getUrl());}
            @Override public boolean shouldOverrideUrlLoading(WebView v,WebResourceRequest r){
                Uri u=r.getUrl();
                if("https".equals(u.getScheme())&&"appassets.androidplatform.net".equals(u.getHost())&&u.getPath()!=null&&u.getPath().startsWith("/assets/"))return false;
                if("https".equals(u.getScheme())){try{startActivity(new Intent(Intent.ACTION_VIEW,u));}catch(Exception ignored){} }
                return true;
            }
        });
        web.setWebChromeClient(new WebChromeClient(){
            @Override public void onGeolocationPermissionsShowPrompt(String origin,GeolocationPermissions.Callback cb){
                if(!trustedOrigin(Uri.parse(origin))){cb.invoke(origin,false,false);return;}
                if(checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION)==PackageManager.PERMISSION_GRANTED){cb.invoke(origin,true,false);}
                else{geo=cb;geoOrigin=origin;requestPermissions(new String[]{Manifest.permission.ACCESS_FINE_LOCATION,Manifest.permission.ACCESS_COARSE_LOCATION},12);}
            }
            @Override public void onPermissionRequest(PermissionRequest req){
                runOnUiThread(()->{
                    if(!trustedOrigin(req.getOrigin())){req.deny();return;}
                    boolean video=false;for(String r:req.getResources())if(PermissionRequest.RESOURCE_VIDEO_CAPTURE.equals(r))video=true;
                    if(!video){req.deny();return;}
                    if(checkSelfPermission(Manifest.permission.CAMERA)==PackageManager.PERMISSION_GRANTED){req.grant(new String[]{PermissionRequest.RESOURCE_VIDEO_CAPTURE});}
                    else{camera=req;requestPermissions(new String[]{Manifest.permission.CAMERA},13);}
                });
            }
            @Override public void onPermissionRequestCanceled(PermissionRequest req){if(camera==req)camera=null;}
            @Override public boolean onShowFileChooser(WebView view, ValueCallback<Uri[]> callback, FileChooserParams params){
                if(fileCallback!=null){fileCallback.onReceiveValue(null);fileCallback=null;}
                if(view.getUrl()==null||!view.getUrl().startsWith(ORIGIN+"/assets/")){callback.onReceiveValue(null);return true;}
                fileCallback=callback;
                try{startActivityForResult(params.createIntent(),21);}catch(Exception e){fileCallback.onReceiveValue(null);fileCallback=null;}
                return true;
            }
            @Override public boolean onCreateWindow(WebView view, boolean dialog, boolean gesture, android.os.Message resultMsg){return false;}
        });
        web.addJavascriptInterface(new VoiceBridge(),"FarmVoice");
        tts=new TextToSpeech(this,status->{ttsReady=status==TextToSpeech.SUCCESS;if(ttsReady&&tts!=null)tts.setOnUtteranceProgressListener(new UtteranceProgressListener(){
            @Override public void onStart(String id){}
            @Override public void onDone(String id){if(id.equals("fp-"+utteranceCounter))emit("ttsDone","");}
            @Override public void onError(String id){if(id.equals("fp-"+utteranceCounter))emit("ttsDone","");}
        });});
        web.loadUrl(ORIGIN+"/assets/index.html");
    }
    private boolean trustedOrigin(Uri u){return "https".equals(u.getScheme())&&"appassets.androidplatform.net".equals(u.getHost());}
    private void emit(String type,String val){if(destroyed)return;runOnUiThread(()->{if(web!=null&&!destroyed)web.evaluateJavascript("window.farmpikNative && window.farmpikNative("+JSONObject.quote(type)+","+JSONObject.quote(val)+")",null);});}
    private class VoiceBridge {
        @JavascriptInterface public void listen(String lang){runOnUiThread(()->{
            pendingLanguage="mr".equals(lang)?"mr":"en";
            if(checkSelfPermission(Manifest.permission.RECORD_AUDIO)!=PackageManager.PERMISSION_GRANTED)requestPermissions(new String[]{Manifest.permission.RECORD_AUDIO},11);
            else startListening();
        });}
        @JavascriptInterface public void speak(String text,String lang){runOnUiThread(()->{
            if(!ttsReady||tts==null){emit("ttsDone","");return;}
            int supported=tts.setLanguage("mr".equals(lang)?Locale.forLanguageTag("mr-IN"):Locale.forLanguageTag("en-IN"));
            if(supported==TextToSpeech.LANG_MISSING_DATA||supported==TextToSpeech.LANG_NOT_SUPPORTED){emit("ttsDone","");return;}
            tts.setSpeechRate(.92f);
            String id="fp-"+(++utteranceCounter);
            if(tts.speak(text,TextToSpeech.QUEUE_FLUSH,null,id)==TextToSpeech.ERROR)emit("ttsDone","");
        });}
        @JavascriptInterface public void stopSpeaking(){runOnUiThread(()->{utteranceCounter++;if(tts!=null)tts.stop();});}
    }
    private void startListening(){
        if(tts!=null)tts.stop();
        Intent i=new Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH);
        i.putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL,RecognizerIntent.LANGUAGE_MODEL_FREE_FORM);
        i.putExtra(RecognizerIntent.EXTRA_LANGUAGE,"mr".equals(pendingLanguage)?"mr-IN":"en-IN");
        i.putExtra(RecognizerIntent.EXTRA_MAX_RESULTS,1);
        try{startActivityForResult(i,20);}catch(Exception e){emit("speechError","Speech recognition service is not installed. Please type.");}
    }
    @Override protected void onActivityResult(int req,int result,Intent data){super.onActivityResult(req,result,data);
        if(req==21&&fileCallback!=null){fileCallback.onReceiveValue(WebChromeClient.FileChooserParams.parseResult(result,data));fileCallback=null;return;}
        if(req==20){if(result==RESULT_OK&&data!=null){ArrayList<String> r=data.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS);if(r!=null&&!r.isEmpty()){emit("speech",r.get(0));return;}}
            emit("speechError","");}
    }
    @Override public void onRequestPermissionsResult(int req,String[] permissions,int[] grants){super.onRequestPermissionsResult(req,permissions,grants);
        boolean allowed=grants.length>0&&grants[0]==PackageManager.PERMISSION_GRANTED;
        if(req==11){if(allowed)startListening();else emit("speechError","Microphone permission denied.");}
        if(req==12&&geo!=null){geo.invoke(geoOrigin,allowed,false);geo=null;}
        if(req==13&&camera!=null){if(allowed)camera.grant(new String[]{PermissionRequest.RESOURCE_VIDEO_CAPTURE});else camera.deny();camera=null;}
    }
    @Override public void onBackPressed(){if(web!=null)web.evaluateJavascript("document.getElementById('assistant').hidden ? document.querySelector('[data-go=home]').click() : document.getElementById('assistant-close').click()",null);}
    @Override protected void onDestroy(){destroyed=true;if(fileCallback!=null){fileCallback.onReceiveValue(null);fileCallback=null;}if(tts!=null){tts.stop();tts.shutdown();}if(web!=null){web.removeJavascriptInterface("FarmVoice");web.destroy();web=null;}super.onDestroy();}
}

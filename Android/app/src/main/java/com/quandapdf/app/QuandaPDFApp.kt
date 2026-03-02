package com.quandapdf.app

import android.app.Application

class QuandaPDFApp : Application() {

    override fun onCreate() {
        super.onCreate()
        instance = this
    }

    companion object {
        lateinit var instance: QuandaPDFApp
            private set
    }
}

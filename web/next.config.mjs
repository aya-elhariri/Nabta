export default {
 poweredByHeader:false,
 devIndicators:false,
 async rewrites(){return [{source:'/api/v1/:path*',destination:(process.env.API_URL||'http://127.0.0.1:8137')+'/api/v1/:path*'}]},
 async headers(){return [{source:'/:path*',headers:[{key:'X-Frame-Options',value:'DENY'},{key:'Referrer-Policy',value:'same-origin'},{key:'X-Content-Type-Options',value:'nosniff'}]}]}
}


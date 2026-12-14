package main

import "net/http"

func main() {
	http.HandleFunc("/price", priceHandler)
	http.ListenAndServe(":8080", nil)
}

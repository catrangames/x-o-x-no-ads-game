extends Node

signal supporter_status_changed(is_supporter: bool)
signal purchase_completed(product_id: String, title: String)
signal purchase_failed(reason: String)

const SAVE_PATH := "user://supporter.cfg"

# Google Play Console Product IDs (match these in Play Console -> Monetize -> Products)
const PRODUCTS_INAPP := [
	{"id": "coffee_tip_099", "icon": "coffee", "title_key": "coffee_t1_title", "desc_key": "coffee_t1_desc", "price": "$0.99"},
	{"id": "coffee_tip_299", "icon": "coffee", "title_key": "coffee_t2_title", "desc_key": "coffee_t2_desc", "price": "$2.99"},
	{"id": "coffee_tip_499", "icon": "star", "title_key": "coffee_t3_title", "desc_key": "coffee_t3_desc", "price": "$4.99"},
	{"id": "coffee_tip_999", "icon": "flame", "title_key": "coffee_t4_title", "desc_key": "coffee_t4_desc", "price": "$9.99"}
]

const PRODUCT_SUB_MONTHLY := {
	"id": "coffee_sub_099_monthly",
	"icon": "star",
	"title_key": "coffee_sub_title",
	"desc_key": "coffee_sub_desc",
	"price": "$0.99 / ay"
}

const PLAY_STORE_PACKAGE := "com.catrangames.xox"

var is_supporter: bool = false
var total_coffees: int = 0
var _billing: Object = null
var _is_v7_plugin: bool = false
var _pending_product_id: String = ""
var _price_overrides: Dictionary = {}


func _ready() -> void:
	_load_state()
	_init_google_play_billing()


func has_native_billing() -> bool:
	return _billing != null


func get_display_price(product_id: String, default_price: String) -> String:
	if _price_overrides.has(product_id):
		return str(_price_overrides[product_id])
	if product_id == str(PRODUCT_SUB_MONTHLY["id"]):
		return "$0.99 / ay" if I18n.lang == "tr" else "$0.99 / mo"
	return default_price


func request_support_purchase(product_id: String, is_subscription: bool) -> void:
	_pending_product_id = product_id

	if _billing != null:
		var result: Variant
		if _is_v7_plugin:
			if is_subscription and _billing.has_method("subscribe"):
				result = _billing.call("subscribe", [product_id])
			elif _billing.has_method("purchase"):
				result = _billing.call("purchase", [product_id], false)
		else:
			if is_subscription and _billing.has_method("purchaseSubscription"):
				result = _billing.call("purchaseSubscription", product_id)
			elif _billing.has_method("purchase"):
				result = _billing.call("purchase", product_id)

		if typeof(result) == TYPE_DICTIONARY:
			var res_dict: Dictionary = result
			if int(res_dict.get("status", OK)) != OK:
				purchase_failed.emit("Google Play Error")
		return

	if OS.get_name() == "Android":
		OS.shell_open("market://details?id=" + PLAY_STORE_PACKAGE)
		purchase_failed.emit("Google Play Store")
		return

	# Smooth preview flow in Editor / Windows
	await get_tree().create_timer(0.45).timeout
	_grant_supporter(product_id)


func _init_google_play_billing() -> void:
	# Support both modern Godot 4 AndroidIAPP (Billing Library v7+) and GodotGooglePlayBilling
	if Engine.has_singleton("AndroidIAPP"):
		_billing = Engine.get_singleton("AndroidIAPP")
		_is_v7_plugin = true
		if _billing.has_signal("startConnection"):
			_billing.connect("startConnection", _on_billing_connected)
		if _billing.has_signal("connected"):
			_billing.connect("connected", _on_billing_connected)
		if _billing.has_signal("query_product_details"):
			_billing.connect("query_product_details", _on_product_details_v7)
		if _billing.has_signal("purchase"):
			_billing.connect("purchase", _on_purchase_v7)
		if _billing.has_signal("purchase_error"):
			_billing.connect("purchase_error", _on_purchase_error)
		if _billing.has_method("startConnection"):
			_billing.call("startConnection")
	elif Engine.has_singleton("GodotGooglePlayBilling"):
		_billing = Engine.get_singleton("GodotGooglePlayBilling")
		_is_v7_plugin = false
		if _billing.has_signal("connected"):
			_billing.connect("connected", _on_billing_connected)
		if _billing.has_signal("sku_details_query_completed"):
			_billing.connect("sku_details_query_completed", _on_sku_details_completed)
		if _billing.has_signal("purchases_updated"):
			_billing.connect("purchases_updated", _on_purchases_updated)
		if _billing.has_signal("purchase_error"):
			_billing.connect("purchase_error", _on_purchase_error)
		if _billing.has_method("startConnection"):
			_billing.call("startConnection")


func _on_billing_connected() -> void:
	if _billing == null:
		return
	var inapp_ids := PackedStringArray()
	for item in PRODUCTS_INAPP:
		inapp_ids.append(str(item["id"]))
	var sub_id := str(PRODUCT_SUB_MONTHLY["id"])

	if _is_v7_plugin and _billing.has_method("queryProductDetails"):
		_billing.call("queryProductDetails", Array(inapp_ids), "inapp")
		_billing.call("queryProductDetails", [sub_id], "subs")
	elif _billing.has_method("querySkuDetails"):
		_billing.call("querySkuDetails", inapp_ids, "inapp")
		_billing.call("querySkuDetails", PackedStringArray([sub_id]), "subs")


func _on_product_details_v7(response: Dictionary) -> void:
	var list_var: Variant = response.get("product_details_list", [])
	if typeof(list_var) != TYPE_ARRAY:
		return
	for entry in list_var as Array:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = entry
		var pid: String = str(d.get("product_id", ""))
		var price: String = str(d.get("formatted_price", ""))
		if pid != "" and price != "":
			_price_overrides[pid] = price


func _on_sku_details_completed(sku_details: Array) -> void:
	for entry in sku_details:
		if typeof(entry) == TYPE_DICTIONARY:
			var d: Dictionary = entry
			var sku: String = str(d.get("sku", ""))
			var price: String = str(d.get("price", ""))
			if sku != "" and price != "":
				_price_overrides[sku] = price


func _on_purchase_v7(response: Dictionary) -> void:
	var purchases_var: Variant = response.get("purchases_list", [])
	if typeof(purchases_var) == TYPE_ARRAY:
		_on_purchases_updated(purchases_var as Array)


func _on_purchases_updated(purchases: Array) -> void:
	for purchase in purchases:
		if typeof(purchase) != TYPE_DICTIONARY:
			continue
		var purchase_dict: Dictionary = purchase
		var state: int = int(purchase_dict.get("purchase_state", 1))
		if state == 1: # PURCHASED
			var token: String = str(purchase_dict.get("purchase_token", ""))
			var sku: String = str(purchase_dict.get("sku", purchase_dict.get("product_id", _pending_product_id)))
			if sku == str(PRODUCT_SUB_MONTHLY["id"]):
				if not bool(purchase_dict.get("is_acknowledged", false)) and _billing.has_method("acknowledgePurchase"):
					_billing.call("acknowledgePurchase", token)
			else:
				if _billing.has_method("consumePurchase"):
					_billing.call("consumePurchase", token)
			_grant_supporter(sku)


func _on_purchase_error(_code: int, message: String) -> void:
	purchase_failed.emit(message)


func _grant_supporter(product_id: String) -> void:
	is_supporter = true
	total_coffees += 1
	_save_state()
	supporter_status_changed.emit(true)

	var found_title := I18n.t("coffee")
	if product_id == str(PRODUCT_SUB_MONTHLY["id"]):
		found_title = I18n.t(str(PRODUCT_SUB_MONTHLY["title_key"]))
	else:
		for item in PRODUCTS_INAPP:
			if str(item["id"]) == product_id:
				found_title = I18n.t(str(item["title_key"]))
				break
	purchase_completed.emit(product_id, found_title)


func _load_state() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		is_supporter = bool(cfg.get_value("support", "is_supporter", false))
		total_coffees = int(cfg.get_value("support", "total_coffees", 0))


func _save_state() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("support", "is_supporter", is_supporter)
	cfg.set_value("support", "total_coffees", total_coffees)
	cfg.save(SAVE_PATH)

# DynamicScaffold
DynamicScaffold generates CRUD pages and supports drag-and-drop reordering through a configurable set of shared views.

## Features

* Generate pages dynamically from shared view templates.
* Use responsive layouts with touch support.
* Reorder records and paginate lists.
* Upload images with previews.
* Crop uploaded images.
* Build translated form fields with [globalize](https://github.com/globalize/globalize).
* Build nested forms with [cocoon](https://github.com/nathanvda/cocoon).
* Render forms and lists with Bootstrap 4 or 5. Bootstrap 3 is no longer supported.
* Customize lists, forms, and controller behavior.

Version 3.2.0 supports Rails 8.0/8.1 and has been tested with Rails 8.1.4 on Ruby 4.0.9, using CarrierWave 3.1.4 in the sample application. Version 3.1.0 was also tested on Ruby 3.4.12. Bootstrap 4/5 are supported; Bootstrap 3 is no longer a supported target.

Version 3.2.0 adds `config.form.group` to organize related fields under a legend, with customizable legend HTML attributes. Existing field names, defaults, and validation behavior are preserved.

Version 3.2.1 makes group legends inherit the form's font size so they match field labels when the base font size is customized.

Version 3.2.2 rolls back all database changes when `create`, `update`, or `destroy` fails. Previously, association changes could remain after a validation error or a refused deletion. Changes made in blocks passed to these actions are also rolled back on failure.

Version 3.1.2 fixes a `FrozenError` when rendering new/edit forms with `preview_max_size` on a `carrierwave_image` field. Configured maximum preview width and height are preserved.

<img src="images/list_with_pager.png">

<img src="images/form.png">

## Installation

Add this line to your application's Gemfile:

```ruby
gem 'dynamic_scaffold', '~> 3.1'
```

Then install the gem:
```bash
$ bundle
```

## Usage

### Routes

Call `dynamic_scaffold_for` with the resource name in your routes file:

```rb
# config/routes.rb
Rails.application.routes.draw do
  dynamic_scaffold_for 'shops'
end
```

This generates the standard resource routes, except `show`, plus a collection route for reordering records:

```
sort_shops PATCH  /shops/sort(.:format)     shops#sort
     shops GET    /shops(.:format)          shops#index
           POST   /shops(.:format)          shops#create
  new_shop GET    /shops/new(.:format)      shops#new
 edit_shop GET    /shops/:id/edit(.:format) shops#edit
      shop PATCH  /shops/:id(.:format)      shops#update
           PUT    /shops/:id(.:format)      shops#update
           DELETE /shops/:id(.:format)      shops#destroy
```

### Generate a controller and views

Start with a model for the records you want to manage. If you do not have one yet, generate it first:

```
rails generate model Shop
```

Then generate the controller and views:

```
rails generate dynamic_scaffold shops
      create  app/controllers/shops_controller.rb
      create  app/views/shops/edit.html.erb
      create  app/views/shops/index.html.erb
      create  app/views/shops/new.html.erb
```

You can also specify a namespace and, optionally, an explicit model name:

```
rails generate dynamic_scaffold namespace/plural_model
rails generate dynamic_scaffold namespace/controller Model
```

#### Options

##### content_for

Use `--content_for` to wrap the generated view content in a `content_for` block:

```
rails generate dynamic_scaffold admin/shops --content_for admin_body
```

```erb
<%# app/views/admin/shops/edit.html.erb %>
<% content_for :admin_body do %>
  <%= render 'dynamic_scaffold/bootstrap/edit' %>
<% end %>
```

##### controller_base

Use `--controller_base` to choose the superclass for the generated controller:

```
rails generate dynamic_scaffold admin/shops --controller_base Admin::BaseController
```

```ruby
# app/controllers/admin/shops_controller.rb
class Admin::ShopsController < Admin::BaseController
  include DynamicScaffold::Controller
  dynamic_scaffold Shop do |config|
  end
end
```

### Set up CSS and JavaScript

Load the DynamicScaffold stylesheet for your Bootstrap version and include the JavaScript assets:

```scss
// app/assets/stylesheets/application.scss
@import 'dynamic_scaffold/bootstrap4';
// Or, for Bootstrap 5, use this import instead:
// @import 'dynamic_scaffold/bootstrap5';
```

```js
// app/assets/javascripts/application.js
//= require dynamic_scaffold
```

### Customization

Configure the scaffold in the block passed to `dynamic_scaffold`:

```rb
# app/controllers/shops_controller.rb
class ShopsController < ApplicationController
  include DynamicScaffold::Controller
  dynamic_scaffold Shop do |config|
    # Configure the scaffold here.
    # `config` is a DynamicScaffold::Config instance.
  end
end
```

#### Customize the list

Use `config.list` to customize the list:

```rb
# app/controllers/shops_controller.rb
class ShopsController < ApplicationController
  include DynamicScaffold::Controller
  dynamic_scaffold Shop do |config|
    # Hide the Add button and disable the new action. The create action remains available.
    config.list.add_button = false
    # or
    config.list.add_button do
      # This block runs in the view context.
      params[:foo] != '1'
    end

    # Hide the Edit buttons and disable the edit action. The update action remains available.
    config.list.edit_buttons = false
    # or
    config.list.edit_buttons do |record|
      # This block runs in the view context.
      # Return true to show the button for this record.
      record.id == 1
    end

    # Hide the Delete buttons. The destroy action remains available.
    config.list.destroy_buttons = false
    # or
    config.list.destroy_buttons do |record|
      # This block runs in the view context.
      # Return true to show the button for this record.
      record.id == 1
    end

    # Use filter for queries that cannot be expressed with config.scope.
    # Return an ActiveRecord::Relation, or nil to keep the original query.
    config.list.filter do |query|
      query.where(parent_id: nil)
    end

    # Set the heading displayed for each record in the list.
    # Pass an attribute name, or use a block:
    config.list.title(:name)
    # or
    # config.list.title do |record|
    #   record.name
    # end

    # Add a CSS class to each row based on the record.
    config.list.row_class do |record|
      'disabled' unless record.active?
    end

    # The first argument is a model attribute name.
    # The final hash supplies HTML attributes for the list item.
    # Use label to override the translated model attribute name.
    config.list.item(:id, style: 'width: 80px').label('Number')
    config.list.item :name, style: 'width: 120px'

    # Use a block to customize the displayed value.
    config.list.item :updated_at, style: 'width: 180px' do |rec, name|
      rec.public_send(name)&.strftime('%Y-%m-%d %H:%M:%S')
    end

    # Omit the attribute name to display custom content.
    # The block runs in the view context, so view helpers are available.
    config.list.item do |rec|
      link_to "Edit #{rec.name}", dynamic_scaffold_path(:edit, id: rec.id)
    end

    # Display an item only when the block returns a truthy value.
    config.list.item(:name).show_only {|rec| rec.foobar? }
  end
end
```

#### Customize the form

Use `config.form` to customize the new and edit forms:

```rb
# app/controllers/shops_controller.rb
class ShopsController < ApplicationController
  include DynamicScaffold::Controller
  dynamic_scaffold Shop do |config|
    # config.form.item(type, name, html_attributes)
    # or
    # config.form.item(type, name, options, html_attributes)
    #
    # Supported Rails form helper types include:
    # text_field, check_box, radio_button, password_field, hidden_field, file_field, text_area, color_field,
    # collection_check_boxes, collection_radio_buttons, collection_select, grouped_collection_select,
    # time_select, date_select, datetime_select, date_field, datetime_local_field, number_field, telephone_field

    # Labels default to the translated model attribute name.
    config.form.item :text_field, :name
    # Override the label text and optionally supply HTML attributes.
    config.form.item(:text_field, :name).label('Shop Name', class: 'h3')
    # Use a block to customize the label markup.
    config.form.item(:text_field, :name).label do |text, depth, attrs|
      # This block runs in the view context.
      # View helpers and variables are available here.
      tag.div class: 'h3 mb-1' do
        tag.label text, **attrs
      end
    end

    # Set a default value for the new form.
    config.form.item(:text_field, :name).default('Foo Bar')
    # Defaults can also be calculated in a block.
    config.form.item(:text_field, :name).default do
      Shop.find_by(id: params[:shop_id])&.name
    end

    # Hidden fields do not display a label by default.
    config.form.item :hidden_field, :id
    # An explicitly supplied label is still displayed.
    config.form.item(:hidden_field, :id).label 'ID'

    # The final hash supplies HTML attributes for the input.
    config.form.item :text_area, :memo, rows: 8

    # Collection fields accept the arguments of the corresponding Rails form helper.
    config.form.item(:collection_select,
      :category_id, Category.all, :id, :name, include_blank: 'Select Category'
    )
    config.form.item(:collection_check_boxes, :state_ids, State.all, :id, :name)
    config.form.item(:collection_radio_buttons, :status, Shop.statuses.map{|k, _v| [k, k.titleize]}, :first, :last)

    # Pass a proc or lambda to evaluate an argument in the view context at render time.
    config.form.item(:collection_select, :category_id, -> { Category.where(area_id: params[:area_id]) }, :id, :name)

    # Use :block to render a custom field.
    # The block runs in the view context, so view helpers are available.
    config.form.item :block, :free do |form, field|
      content_tag :div, class: 'foobar' do
        form.text_field field.name, class: 'foobar'
      end
    end

    # Custom fields support labels too. Attach the rendering block to item.
    config.form.item(:block, :free) do |form, field|
      form.text_field field.name, class: 'foobar'
    end.label('Free Value')

    # Insert custom HTML before or after an input.
    config.form.item(:file_field, :image).label('Image').insert(:after) do |rec|
      tag.label for: :delete_image do
        concat tag.input type: :checkbox, id: :delete_image, name: 'shop[delete_image]'
        concat 'Delete image'
      end
    end

    # Permit additional parameters submitted by custom inputs.
    config.form.permit_params(:delete_image)

    # Add explanatory text below a field.
    config.form.item(:text_field, :name).note do
      tag.p 'Enter the name that customers will see.'
    end
  end
end
```

##### Rendering custom form fields with a partial

A `:block` item displays the block's return value. Because the block runs in
the view context, you can return the HTML from Rails' `render` helper instead
of building HTML directly in the controller configuration.

For example, in a `UsersController` scaffold for `User`, define a custom field
for a collection of sales types. This example assumes the application provides
`SalesType` and a `User#supported_sales_type_ids` association reader and writer:

```ruby
config.form.item(:block, :supported_sales_type_ids, multiple: true) do |form, field|
  render 'supported_sales_types', form: form, field: field
end.label('対応メニュー')
```

Place the markup in `app/views/users/_supported_sales_types.html.erb`:

```erb
<%= form.hidden_field(field.name, value: '', multiple: true) %>

<% SalesType.order(:name).each do |sales_type| %>
  <% checkbox_id = "user_supported_sales_type_#{sales_type.id}" %>

  <div>
    <%= form.check_box(
      field.name,
      {
        id: checkbox_id,
        multiple: true,
        include_hidden: false
      },
      sales_type.id
    ) %>
    <%= label_tag checkbox_id, sales_type.name %>
  </div>
<% end %>
```

The `form` local is the existing scaffold form's builder. Do not add another
`form_with` in the partial: these inputs are submitted by the original form's
save button. The `field` local is the configured form item; `field.name` is
`:supported_sales_type_ids`, so the builder generates inputs for that attribute.

Set `multiple: true` on the `:block` item so DynamicScaffold permits the
attribute as an array parameter. Also set it on the input helpers to generate
array-valued input names (`user[supported_sales_type_ids][]`); the item's
options are not automatically forwarded to helpers inside the block.

The empty hidden field ensures the parameter is submitted even when every
checkbox is unchecked, allowing the association to be cleared. Each checkbox
uses `include_hidden: false` because the partial already supplies that shared
empty value, rather than needing a hidden unchecked value for every checkbox.

You can extend the partial with categories, collapsible sections, or other
complex markup. Keeping this rendering in ERB makes it easier to maintain than
assembling HTML inside the controller configuration. To share the partial
across controllers, use an explicit path such as
`render 'users/supported_sales_types', form: form, field: field`.

##### Grouping form items

Use `config.form.group` to display related items inside a `<fieldset>` with a
`<legend>` on new and edit forms:

```ruby
config.form.item(:text_field, :name)
config.form.group('Publication') do |group|
  group.legend(class: 'publication-legend')
  group.item(:collection_radio_buttons, :status, Shop.statuses.keys, :itself, :humanize)
       .label('Publication status')
  group.item(:text_area, :memo).note { 'Additional publication details' }
end
```

Ordinary items and groups appear in definition order, and a form can contain
multiple groups. `group.item` accepts the same arguments and block as
`config.form.item` and returns the same item object, supporting methods such as
`.label`, `.note`, and `.default`.

Like `.label(class: '...')` on an item, `group.legend(class: '...')` adds a
custom class to the legend while preserving `ds-legend` and the group title.
Other HTML attributes such as `id` and `style` are also supported. To change
the title as well, use `group.legend('New title', class: '...')`.

Groups only affect presentation: parameter names, defaults, validation errors,
and saving work as before. `form.items` still lists all items, including grouped
items, while `form.elements` includes group boundaries for rendering. Groups do
not create nested attributes or add JavaScript behavior.

##### carrierwave_image

Use `carrierwave_image` to add an image upload field with a preview. It integrates with [CarrierWave](https://github.com/carrierwaveuploader/carrierwave) to store images associated with your records.

For example, mount an uploader on the `thumb` attribute of the `Shop` model:

```rb
class Shop < ApplicationRecord
  mount_uploader :thumb, ShopThumbUploader
end
```

Then configure the field in your controller:

```rb
class ShopsController < ApplicationController
  include DynamicScaffold::Controller
  dynamic_scaffold Shop do |config|
    config.form.item(
      :carrierwave_image,
      :thumb,
      preview_max_size: {width: '300px', height: '300px'},
      removable: false # Hide the image removal button. Defaults to true.
    )
  end
end
```

To require an image, add a validation to your model; `removable: false` only disables the removal control.

The field also supports image cropping with [Cropper.js](https://github.com/fengyuanchen/cropperjs). See [Crop the image](https://github.com/gomo/dynamic_scaffold/wiki/Crop-the-image) for setup instructions.

##### globalize_fields

Use `globalize_fields` to edit attributes translated with [Globalize](https://github.com/globalize/globalize):

```rb
class ShopsController < ApplicationController
  include DynamicScaffold::Controller
  dynamic_scaffold Shop do |config|
    config.form
      # Generate an input for each locale in this hash.
      .item(:globalize_fields, { en: 'English', ja: 'Japanese' }, style: 'width: 78px;')
      # Use for to specify the field type, such as :text_field or :text_area,
      # followed by the translated attribute name.
      .for(:text_field, :keyword)
  end
end
```

See [Model setting for globalize](https://github.com/gomo/dynamic_scaffold/wiki/Model-setting-for-globalize) for model configuration and validation examples.

##### cocoon

Use `cocoon` to build nested forms with [Cocoon](https://github.com/nathanvda/cocoon):

```rb
  # Define the fields for associated records.
  config.form.item(:cocoon, :shop_memos, add_text: 'Add Memo') do |form|
    # This builder configures the nested fields rendered with fields_for.
    form.item(:hidden_field, :id)
    form.item(:text_field, :title)
    form.item(:text_area, :body)
  end.filter do |records|
    # Use filter to control the order of associated records.

    # Put unsaved records first, then sort saved records by ID in descending order.
    records.partition do |rec|
      rec.id.nil?
    end.yield_self do |nils, others|
      nils + others.sort_by {|rec| -rec.id }
    end
  end
```

##### json_object

Use `json_object` to edit a JSON object stored as a string in a database column, with individual form fields and validations. See [Handling JSON object string columns](https://github.com/gomo/dynamic_scaffold/wiki/Handling-json-object-string-column) for details.

#### Override actions

Override `index`, `create`, or `update` and pass a block to `super` to customize their behavior:

```rb
def index
  super do |records|
    # `records` is an ActiveRecord::Relation.
    # Return an ActiveRecord::Relation, or nil to keep the original relation.
    records
  end
end

# The same pattern can be used in create.
def update
  super do |record|
    # `record` is the model instance with the submitted attributes assigned.
    # This block runs before the record is saved.
    # If the save fails, database changes made in this block are rolled back.
  end
end
```

### Sorting

To let users reorder records on the list page, add an integer column to store their positions:

```rb
class CreateCountries < ActiveRecord::Migration[5.1]
  def change
    create_table :countries do |t|
      t.string :name
      t.integer :sequence
    end
  end
end
```

```
rails generate dynamic_scaffold countries
```

```rb
# app/controllers/countries_controller.rb
class CountriesController < ApplicationController
  include DynamicScaffold::Controller
  dynamic_scaffold Country do |config|
    config.list.sorter sequence: :desc
  end
end
```

<img src="images/sorter.gif">

### Pagination

Enable pagination with [Kaminari](https://github.com/kaminari/kaminari):

```rb
# app/controllers/shops_controller.rb
class ShopsController < ApplicationController
  include DynamicScaffold::Controller
  dynamic_scaffold Shop do |config|
    config.list.pagination per_page: 20
  end
end
```

The pagination options and their defaults are:

```
per_page: 25,             # Records per page.
window: 0,                # Kaminari option.
outer_window: 0,          # Kaminari option.
left: 0,                  # Kaminari option.
right: 0,                 # Kaminari option.
param_name: :page,        # Kaminari option.
total_count: true,        # Show the current page and total number of pages, e.g. 2 / 102.
end_buttons: true,        # Show links to the first and last pages.
neighbor_buttons: true,   # Show links to the previous and next pages.
gap_buttons: false,       # Show gaps between page ranges.
highlight_current: false, # Highlight the current page.
```

### Scoping

Scope the records managed by a scaffold using URL parameters:

For example, you can manage users separately for each role:
```rb
create_table :users do |t|
  t.string :email, null: false
  t.string :encrypted_password, null: false
  t.integer :role, limit: 2, null: false
end

class User < ApplicationRecord
  enum :role, { admin: 1, staff: 2, member: 3 }
end
```

Define a route that includes the role:

```rb
Rails.application.routes.draw do
  dynamic_scaffold_for 'users/:role', controller: 'users', as: 'users', role: Regexp.new(User.roles.keys.join('|'))
end
```

```
sort_users PATCH  /users/:role/sort(.:format)     users#sort
     users GET    /users/:role(.:format)          users#index
           POST   /users/:role(.:format)          users#create
  new_user GET    /users/:role/new(.:format)      users#new
 edit_user GET    /users/:role/:id/edit(.:format) users#edit
      user PATCH  /users/:role/:id(.:format)      users#update
           PUT    /users/:role/:id(.:format)      users#update
           DELETE /users/:role/:id(.:format)      users#destroy
```

Then configure the scope in the controller:

```rb
# app/controllers/users_controller.rb
class UsersController < ApplicationController
  include DynamicScaffold::Controller
  dynamic_scaffold User do |c|
    c.scope [:role]
  end
end
```

Scopes can also contain fixed values:

```rb
# app/controllers/users_controller.rb
class UsersController < ApplicationController
  include DynamicScaffold::Controller
  dynamic_scaffold User do |c|
    c.scope [{ role: 'admin' }]
  end
end
```

By default, submitted attributes must not conflict with the scope values. Set `changeable: true` to allow a record to move out of the current scope:

```rb
# app/controllers/users_controller.rb
class UsersController < ApplicationController
  include DynamicScaffold::Controller
  dynamic_scaffold User do |c|
    c.scope([:role], changeable: true)
  end
end
```

#### Limit the number of records

Use `max_count` to limit how many records can be created within the current scope:

```rb
# app/controllers/users_controller.rb
class UsersController < ApplicationController
  include DynamicScaffold::Controller
  dynamic_scaffold User do |c|
    c.max_count 10
  end
end
```

Set `lock: true` to apply ActiveRecord locking to the count query. Locking behavior depends on your database:

```rb
# app/controllers/users_controller.rb
class UsersController < ApplicationController
  include DynamicScaffold::Controller
  dynamic_scaffold User do |c|
    c.max_count 10, lock: true
  end
end
```

For custom locking, supply a block. It runs inside the create transaction, before the count query:

```rb
# app/controllers/users_controller.rb
class UsersController < ApplicationController
  include DynamicScaffold::Controller
  dynamic_scaffold User do |c|
    c.max_count 10 do |record|
      ActiveRecord::Base.connection.execute("...")
    end
  end
end
```

The count includes only records matched by `scope` and `list.filter`.

### View helpers

#### dynamic_scaffold.title

Read the model name, action title, or full page title through `dynamic_scaffold.title`:

```erb
<%# app/views/your_resources/index.html.erb %>
<%= dynamic_scaffold.title.current.name %>
<!-- Shop -->

<%= dynamic_scaffold.title.current.action %>
<!-- List -->

<%= dynamic_scaffold.title.current.full %>
<!-- Shop List -->
```

Use an action name to retrieve the title for another page:

```erb
<%# app/views/your_resources/index.html.erb %>
<%= dynamic_scaffold.title.new.full %>
<!-- Create Shop -->
```

Set `config.title.name` to override the translated model name:

```rb
# app/controllers/shops_controller.rb
class ShopsController < ApplicationController
  include DynamicScaffold::Controller
  dynamic_scaffold Shop do |config|
    config.title.name = 'Model'
  end
end
```

Use a block to calculate the name dynamically, for example from a URL parameter:

```rb
# app/controllers/shops_controller.rb
class ShopsController < ApplicationController
  include DynamicScaffold::Controller
  dynamic_scaffold Shop do |config|
    config.title.name do
      I18n.t "enum.user.role.#{params[:role]}", default: params[:role].titleize
    end
  end
end
```

#### dynamic_scaffold_path

Call `dynamic_scaffold_path` with an action name to get its path. For example, use it to build breadcrumbs:

```erb
<ol class="breadcrumb">
  <%= yield :breadcrumb_before %>
  <% if params['action'] == 'index' %>
    <li class="active"><%= dynamic_scaffold.title.current.name %></li>
  <% else %>
    <li><%= link_to dynamic_scaffold.title.index.name, dynamic_scaffold_path(:index) %></li>
    <li class="active"><%= dynamic_scaffold.title.current.action %></li>
  <% end %>
</ol>
```

#### dynamic_scaffold.vars

Use `config.vars` to lazily load and reuse a value within the current request. Access it in views through `dynamic_scaffold.vars`:

```rb
# app/controllers/shops_controller.rb
class ShopsController < ApplicationController
  include DynamicScaffold::Controller
  dynamic_scaffold Shop do |config|
    config.vars :shop_type do
      ShopType.find(params['shop_type_id'])
    end
  end
end
```

```erb
<%# In your view %>
<%= dynamic_scaffold.vars.shop_type.name %>
```

## Contributing

* Run the test suite with `bundle exec rspec`.
* The project includes a [RuboCop](https://github.com/rubocop/rubocop) configuration, but it needs updating before linting can be enabled (see below).

### Development hints

Keep changes compatible with both Bootstrap 4 and 5. Compare the `/en/controls/master/shops` (Bootstrap 4) and `/en/bootstrap5/shops` (Bootstrap 5) sample pages.

### Continuous integration

GitHub Actions runs RSpec and compiles the Bootstrap 4/5 stylesheets on Ubuntu,
using `.ruby-version` and the dependencies pinned in `Gemfile.lock`. A fresh
SQLite test database is loaded from the dummy application's schema for each run.

CI is opt-in on development branches:

* A push to `master` runs CI regardless of the commit message.
* Other branch pushes run CI only when the latest commit message contains `[run ci]`.
* Creating or updating a PR does not trigger a separate run.
* Ordinary development pushes leave the job skipped without allocating a runner.

Only add `[run ci]` when CI execution is explicitly requested. If there are no
changes to commit, use `git commit --allow-empty -m "Run tests [run ci]"` and push.
Check the actual Actions result for the latest code before reporting CI success.
Local tests remain required regardless of whether CI runs.

The check is named `RSpec and assets`. GitHub reports skipped jobs as successful,
so making this a required check alone does not guarantee that tests ran on a
development branch. Existing branch protection settings are not changed by this
workflow. The old Travis CI configuration has been removed.

RuboCop is not part of this workflow yet: the existing `.rubocop.yml` uses
removed or renamed cops and must be updated before it can run.

## License
The gem is available as open source under the terms of the [MIT License](http://opensource.org/licenses/MIT).

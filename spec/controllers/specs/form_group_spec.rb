# frozen_string_literal: true

require 'rails_helper'

RSpec.describe SpecsController, type: :controller do
  render_views

  let(:category) { FactoryBot.create(:category) }
  let(:states) { FactoryBot.create_list(:state, 2) }
  let(:shop) { FactoryBot.create(:shop) }
  let(:attributes) do
    { name: 'Grouped shop', memo: 'Group memo', category_id: category.id,
      status: 'published', state_ids: states.map(&:id) }
  end

  before do
    controller.class.send(:dynamic_scaffold, Shop) do |config|
      config.form.item(:text_field, :category_id)
      config.form.group('Details <script>') do |group|
        group.legend(class: 'custom-legend', id: 'details-legend')
        group.item(:text_field, :name).label('Shop name').default('Default shop').note { 'Name note' }
        group.item(:text_field, :memo)
      end
      config.form.item(:collection_check_boxes, :state_ids, State.all, :id, :name)
      config.form.group('Publication') do |group|
        group.item(:collection_radio_buttons, :status, Shop.statuses.keys.map { |value| [value, value] }, :first, :last)
      end
      config.form.item(:block, :footer) { 'Form footer' }
    end
  end

  def document
    Nokogiri::HTML(response.body)
  end

  %i[new edit].each do |action|
    it "renders normal items and multiple groups in definition order on #{action}" do
      get action, params: { locale: :en, id: shop.id }

      expect(response).to be_successful
      elements = document.css('form.ds-form > [data-name], form.ds-form > fieldset')
      expect(elements.map { |node| node['data-name'] || node.at_css('legend').text }).to eq(
        ['shops_category_id', 'Details <script>', 'shops_state_ids', 'Publication', 'shops_footer']
      )
      expect(document.css('fieldset').first.css('[data-name]').map { |node| node['data-name'] }).to eq(
        %w[shops_name shops_memo]
      )
      expect(document.css('legend script')).to be_empty
      expect(document.at_css('legend#details-legend')['class'].split).to eq %w[ds-legend custom-legend]
      expect(document.css('legend').last['class']).to eq 'ds-legend'
      expect(document.at_css('fieldset input[name="shop[name]"]')['value']).to eq(
        action == :new ? 'Default shop' : shop.name
      )
      expect(document.at_css('fieldset .ds-label').text).to eq 'Shop name'
      expect(document.at_css('fieldset .form-text').text).to eq 'Name note'
      expect(document.css('fieldset input[type="radio"]').map { |node| node['name'] }.uniq).to eq ['shop[status]']
    end
  end

  it 'creates grouped values using the original parameter scope' do
    expect do
      post :create, params: { locale: :en, shop: attributes }
    end.to change(Shop, :count).by(1)

    record = assigns(:record).reload
    expect(record.attributes.symbolize_keys.slice(:name, :memo, :category_id, :status)).to eq attributes.except(:state_ids)
    expect(record.state_ids).to match_array attributes[:state_ids]
    expect(response).to redirect_to specs_path
  end

  it 'updates grouped values using the original parameter scope' do
    patch :update, params: { locale: :en, id: shop.id, shop: attributes }

    expect(shop.reload.attributes.symbolize_keys.slice(:name, :memo, :category_id, :status)).to eq attributes.except(:state_ids)
    expect(shop.state_ids).to match_array attributes[:state_ids]
    expect(response).to redirect_to specs_path
  end

  %i[create update].each do |action|
    it "redisplays grouped input and validation messages after invalid #{action}" do
      invalid = attributes.merge(name: 'x')
      if action == :create
        expect { post :create, params: { locale: :en, shop: invalid } }.not_to change(Shop, :count)
      else
        original_name = shop.name
        patch :update, params: { locale: :en, id: shop.id, shop: invalid }
        expect(shop.reload.name).to eq original_name
      end

      expect(response).to render_template(action == :create ? :new : :edit)
      row = document.at_css('fieldset [data-name="shops_name"]')
      expect(row['class']).to include 'has-error'
      expect(row.at_css('input')['value']).to eq 'x'
      assigns(:record).errors.full_messages_for(:name).each do |message|
        expect(row.text).to include message
      end
      expect(document.at_css('fieldset input[name="shop[memo]"]')['value']).to eq 'Group memo'
      expect(document.at_css('fieldset input[type="radio"][checked]')['value']).to eq 'published'
    end
  end
end

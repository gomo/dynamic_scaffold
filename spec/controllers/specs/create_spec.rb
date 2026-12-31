# frozen_string_literal: true

require 'rails_helper'
RSpec.describe SpecsController, type: :controller do
  delegate :dynamic_scaffold, to: :controller
  describe 'Create' do
    it 'should success request new action' do
      controller.class.send(:dynamic_scaffold, Shop) {}

      get :new, params: { locale: :en }
      expect(response).to be_successful
      expect(response).to render_template(:new)
    end

    it 'should fail on without name value.' do
      controller.class.send(:dynamic_scaffold, Shop) {}

      expect do
        post :create, params: { locale: :en, shop: { name: '' } }
      end.to change(Shop, :count).by(0)

      expect(assigns(:record).errors[:name].length).to eq 2
      expect(response).to render_template(:new)
      expect(response).not_to redirect_to specs_path
    end

    it 'should success' do
      controller.class.send(:dynamic_scaffold, Shop) do |c|
        c.form.item(:text_field, :name).label 'Shop Name'
        c.form.item(:text_field, :memo)
        c.form.item(:text_field, :category_id)
        c.form.item(:collection_check_boxes, :state_ids, State.all, :id, :name)
        c.form.item(:text_field, :status)
      end

      category = FactoryBot.create(:category)
      states = FactoryBot.create_list(:state, 3)

      expect do
        post :create, params: { locale: :en, shop: {
          name: 'foobar',
          memo: 'memo memo memo',
          category_id: category.id,
          state_ids: states.pluck(:id),
          status: Shop.statuses.keys.first
        } }
      end.to change(Shop, :count).by(1)
      shop = assigns(:record)
      shop.reload
      expect(shop.name).to eq 'foobar'
      expect(shop.memo).to eq 'memo memo memo'
      expect(shop.category_id).to eq category.id
      expect(shop.states.pluck(:id)).to match_array states.pluck(:id)
      expect(shop.status).to eq Shop.statuses.keys.first

      expect(response).to redirect_to specs_path
    end

    context 'when the save fails' do
      render_views

      let(:category) { FactoryBot.create(:category) }
      let(:state) { FactoryBot.create(:state) }

      before do
        controller.class.send(:dynamic_scaffold, Shop) do |c|
          c.form.item(:text_field, :name)
          c.form.item(:text_field, :memo)
          c.form.item(:text_field, :category_id)
          c.form.item(:text_field, :status)
          c.form.item(:collection_check_boxes, :state_ids, State.all, :id, :name)
          c.form.item :cocoon, :shop_memos do |form|
            form.item(:hidden_field, :id)
            form.item(:text_field, :title)
            form.item(:text_area, :body)
          end
        end
      end

      def shop_params(name:)
        {
          name: name,
          memo: 'edited memo',
          category_id: category.id,
          status: 'draft',
          state_ids: [state.id],
          shop_memos_attributes: { '0': { title: 'memo title', body: 'body' } }
        }
      end

      def input_values(selector)
        Nokogiri::HTML(response.body).css("input#{selector}").map {|e| e['value'] }
      end

      def expect_submitted_values(name:)
        expect(input_values('[name="shop[name]"]')).to eq [name]
        expect(input_values('[name="shop[memo]"]')).to eq ['edited memo']
        expect(input_values('[name="shop[state_ids][]"][checked]')).to eq [state.id.to_s]
        expect(input_values('[name="shop[shop_memos_attributes][0][title]"]')).to eq ['memo title']
        # The form must not refer to the rolled back row as an existing one.
        expect(input_values('[name="shop[shop_memos_attributes][0][id]"]')).to all(be_blank)
      end

      it 'should roll back the changes made in the block and render the submitted values.' do
        controller.define_singleton_method(:create) do
          super() { Country.create!(name: 'created in block', sequence: 1) }
        end
        params = { locale: :en, shop: shop_params(name: '') }

        expect { post :create, params: params }.not_to(change { [Shop.count, ShopMemo.count, Country.count] })
        expect(response).to render_template(:new)
        expect_submitted_values(name: '')
        expect(response.body).to include assigns(:record).errors.full_messages_for(:name).first
      end

      it 'should not save the record when a callback rolls back after the insert.' do
        params = { locale: :en, shop: shop_params(name: 'foobar') }
        # `store_image!` is an `after_save` callback defined by CarrierWave.
        allow_any_instance_of(Shop).to receive(:store_image!).and_raise(ActiveRecord::Rollback)

        expect { post :create, params: params }.not_to(change { [Shop.count, ShopMemo.count, ShopState.count] })
        expect(response).to render_template(:new)
        expect_submitted_values(name: 'foobar')
        expect(assigns(:record)).to be_new_record
      end

      it 'should roll back the changes made in the block inside an outer transaction.' do
        controller.define_singleton_method(:create) do
          Shop.transaction { super() { Country.create!(name: 'created in block', sequence: 1) } }
        end
        params = { locale: :en, shop: shop_params(name: '') }

        expect { post :create, params: params }.not_to change(Country, :count)
        expect(response).to render_template(:new)
      end
    end
  end
end
